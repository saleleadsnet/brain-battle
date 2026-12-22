import type { DocumentReference } from 'firebase-admin/firestore';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import type { Caller, Ctx } from './context.ts';
import { activeProfile, ensureProfile, fail, isAvatar, payload, rateLimit, userRef } from './context.ts';
import { dateKeyFor, DAY_MS, parseDateKey } from './domain/days.ts';
import { validateDisplayName } from './domain/names.ts';
import { dailyBoard, entryRef, weeklyBoard } from './leaderboard.ts';

/** Changes the public name and/or avatar, also on the boards still running. */
export async function updateProfile(ctx: Ctx, caller: Caller, data: unknown) {
  const p = payload(data, ['displayName', 'avatarId']);
  const change: { displayName?: string; avatarId?: string } = {};
  if (p.displayName !== undefined) {
    const v = validateDisplayName(p.displayName);
    if ('error' in v) throw fail('invalid-argument', `name-${v.error}`);
    change.displayName = v.name;
  }
  if (p.avatarId !== undefined) {
    if (!isAvatar(p.avatarId)) throw fail('invalid-argument', 'bad-avatar');
    change.avatarId = p.avatarId;
  }
  const before = await ensureProfile(ctx, caller);
  if (Object.keys(change).length > 0) {
    await rateLimit(ctx, caller.uid, 'updateProfile');
    const today = dateKeyFor(ctx.now());
    await ctx.db.runTransaction(async (tx) => {
      await activeProfile(ctx, tx, caller.uid);
      const entries = await tx.getAll(
        entryRef(ctx, dailyBoard(today), caller.uid),
        entryRef(ctx, weeklyBoard(today), caller.uid),
      );
      tx.update(userRef(ctx, caller.uid), change);
      for (const e of entries) if (e.exists) tx.update(e.ref, change);
    });
  }
  return { displayName: before.displayName, avatarId: before.avatarId, ...change };
}

/** One finished Daily: score, puzzles fully correct, mode, completion time. */
interface Day {
  s: number;
  c: number;
  m: 'local' | 'verified';
  t: number;
}

const ACHIEVEMENT = /^[a-z0-9_]{2,40}$/;

/**
 * Merges the finished days and achievements of this phone into the account
 * and returns the merged whole. A finished day never changes, so there is no
 * "newer" copy to lose: verified beats local, otherwise the first stored
 * result stays. That makes the call safe to repeat in any order.
 *
 * This is the player's own history (streak, Brain Score). It is a claim by
 * the phone, readable only by the player and never used for a leaderboard;
 * `verified` is decided here from the server's own attempt.
 */
export async function syncProgress(ctx: Ctx, caller: Caller, data: unknown) {
  const p = payload(data, ['days', 'achievements']);
  const days = p.days ?? [];
  const achievements = p.achievements ?? {};
  if (!Array.isArray(days) || days.length > 400) throw fail('invalid-argument', 'bad-request', 'bad days');
  if (typeof achievements !== 'object' || achievements === null || Array.isArray(achievements)) {
    throw fail('invalid-argument', 'bad-request', 'bad achievements');
  }
  const now = ctx.now().getTime();
  const isInt = (v: unknown, min: number, max: number): v is number =>
    Number.isInteger(v) && (v as number) >= min && (v as number) <= max;

  const months = new Map<string, Record<string, Day>>();
  const claimed: string[] = [];
  for (const d of days as Record<string, unknown>[]) {
    const date = parseDateKey(d?.dateKey);
    if (!date) throw fail('invalid-argument', 'bad-request', 'bad day');
    if (!isInt(d.score, 0, 1000) || !isInt(d.correct, 0, 5) || !isInt(d.completedAt, 0, Number.MAX_SAFE_INTEGER)) {
      throw fail('invalid-argument', 'bad-request', 'bad day values');
    }
    // A phone whose clock is ahead must not lose the sync of its other days.
    // The day is left out of the reply, so the phone sends it again later.
    // One day of slack: the phone may finish a day right at midnight.
    if (date.getTime() > now + DAY_MS) continue;
    const key = d.dateKey as string;
    if (d.verified === true) claimed.push(key);
    const month = key.slice(0, 7);
    if (!months.has(month)) months.set(month, {});
    months.get(month)![key] = { s: d.score, c: d.correct, m: 'local', t: Math.min(d.completedAt, now) };
  }
  const unlocked: Record<string, number> = {};
  const entries = Object.entries(achievements);
  if (entries.length > 100) throw fail('invalid-argument', 'bad-request', 'too many achievements');
  for (const [id, at] of entries) {
    if (!ACHIEVEMENT.test(id) || !isInt(at, 0, Number.MAX_SAFE_INTEGER)) throw fail('invalid-argument', 'bad-request', 'bad achievement');
    unlocked[id] = Math.min(at, now);
  }

  const profile = await ensureProfile(ctx, caller);
  if (!profile.providers.includes('google')) throw fail('failed-precondition', 'guest-account');
  await rateLimit(ctx, caller.uid, 'syncProgress');

  // Verified days come from the server's own attempts, not from the claim.
  if (claimed.length > 0) {
    const attempts = await ctx.db.getAll(
      ...claimed.map((k) => ctx.db.collection('challengeAttempts').doc(`${caller.uid}_${k}`)),
    );
    for (const a of attempts) {
      if (!a.exists || a.get('status') !== 'final') continue;
      const key = a.get('dateKey') as string;
      months.get(key.slice(0, 7))![key] = {
        s: a.get('score'),
        c: a.get('accuracy'),
        m: 'verified',
        t: (a.get('submittedAt') as Timestamp).toMillis(),
      };
    }
  }

  const progress = userRef(ctx, caller.uid).collection('progress');
  await ctx.db.runTransaction(async (tx) => {
    await activeProfile(ctx, tx, caller.uid);
    const refs = [...months.keys()].map((m) => progress.doc(m));
    const metaRef = progress.doc('achievements');
    const [meta, ...stored] = await tx.getAll(metaRef, ...refs);
    refs.forEach((ref, i) => {
      const have = (stored[i]!.get('days') ?? {}) as Record<string, Day>;
      const incoming = months.get(ref.id)!;
      const changed = Object.entries(incoming).filter(
        ([k, d]) => !have[k] || (d.m === 'verified' && have[k].m === 'local'),
      );
      if (changed.length > 0) tx.set(ref, { days: { ...have, ...Object.fromEntries(changed) } });
    });
    const haveUnlocked = (meta!.get('unlocked') ?? {}) as Record<string, number>;
    const merged = { ...haveUnlocked };
    for (const [id, at] of Object.entries(unlocked)) merged[id] = Math.min(at, merged[id] ?? at);
    if (JSON.stringify(merged) !== JSON.stringify(haveUnlocked)) tx.set(metaRef, { unlocked: merged });
    tx.update(userRef(ctx, caller.uid), { lastSyncedAt: Timestamp.fromMillis(now) });
  });

  const all = await progress.get();
  const outDays: { dateKey: string; score: number; correct: number; verified: boolean; completedAt: number }[] = [];
  let outAchievements: Record<string, number> = {};
  for (const doc of all.docs) {
    if (doc.id === 'achievements') outAchievements = doc.get('unlocked');
    else {
      for (const [k, d] of Object.entries(doc.get('days') as Record<string, Day>)) {
        outDays.push({ dateKey: k, score: d.s, correct: d.c, verified: d.m === 'verified', completedAt: d.t });
      }
    }
  }
  outDays.sort((a, b) => (a.dateKey < b.dateKey ? -1 : 1));
  return { days: outDays, achievements: outAchievements };
}

/**
 * Deletes everything stored about the caller, then the sign-in itself. The
 * profile is marked `deleting` first, which blocks every other function, so
 * nothing new can appear meanwhile. Safe to call again if it was interrupted.
 */
export async function deleteAccount(ctx: Ctx, caller: Caller, data: unknown) {
  if (payload(data, ['confirm']).confirm !== true) throw fail('invalid-argument', 'not-confirmed');
  const { db } = ctx;
  const { uid } = caller;
  const user = userRef(ctx, uid);
  if ((await user.get()).exists) await user.update({ status: 'deleting', settings: FieldValue.delete() });

  const attempts = await db.collection('challengeAttempts').where('uid', '==', uid).get();
  const challenges = await db.collection('friendChallenges').where('creatorUid', '==', uid).get();
  // Every delete is awaited: a failed one must stop here, while the attempts
  // that name the boards still exist, so that a retry finds everything.
  const removeAll = async (refs: DocumentReference[]) => {
    const writer = db.bulkWriter();
    const deletes = refs.map((ref) => writer.delete(ref));
    await Promise.all([...deletes, writer.close()]);
  };
  // Attempts outlive every board (90 days against 30 and 84), so they name
  // all boards this player can be on.
  const boards = new Set<string>();
  for (const a of attempts.docs) {
    if (a.get('kind') !== 'daily') continue;
    boards.add(dailyBoard(a.get('dateKey')));
    boards.add(weeklyBoard(a.get('dateKey')));
  }
  await removeAll([
    ...[...boards].map((b) => entryRef(ctx, b, uid)),
    ...challenges.docs.map((c) => c.ref),
    db.collection('rateLimits').doc(uid),
  ]);
  await removeAll(attempts.docs.map((a) => a.ref));
  await db.recursiveDelete(user);
  try {
    await ctx.auth.deleteUser(uid);
  } catch (e) {
    if ((e as { code?: string }).code !== 'auth/user-not-found') throw e;
  }
  return { deleted: true };
}
