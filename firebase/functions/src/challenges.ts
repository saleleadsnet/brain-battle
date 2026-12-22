import { randomInt } from 'node:crypto';
import { Timestamp } from 'firebase-admin/firestore';
import type { Attempt } from './attempts.ts';
import { CODE_PATTERN, dailyAttemptId, friendAttemptId } from './attempts.ts';
import type { Caller, Ctx } from './context.ts';
import { ensureProfile, fail, payload, rateLimit, stringField } from './context.ts';
import { dateKeyFor, DAY_MS, parseDateKey } from './domain/days.ts';

const ALPHABET = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
const LIFETIME_MS = 7 * DAY_MS;

/**
 * 8 random Crockford characters. The first is G–Z, i.e. format version 8–15
 * of an offline code, which offline codes will never use: the app can always
 * tell a verified challenge from an offline one (39 random bits).
 */
export function randomCode(): string {
  let code = ALPHABET[16 + randomInt(16)]!;
  while (code.length < 8) code += ALPHABET[randomInt(32)]!;
  return code;
}

/** Shares the caller's own finished, verified Daily. One code per day. */
export async function createFriendChallenge(ctx: Ctx, caller: Caller, data: unknown) {
  const p = payload(data, ['dateKey']);
  if (!parseDateKey(p.dateKey)) throw fail('invalid-argument', 'bad-request', 'bad dateKey');
  const profile = await ensureProfile(ctx, caller);
  await rateLimit(ctx, caller.uid, 'createFriendChallenge');
  const attemptRef = ctx.db.collection('challengeAttempts').doc(dailyAttemptId(caller.uid, p.dateKey as string));
  const now = ctx.now();
  for (let tries = 0; tries < 5; tries++) {
    const code = randomCode();
    const ref = ctx.db.collection('friendChallenges').doc(code);
    const created = await ctx.db.runTransaction(async (tx) => {
      const attempt = (await tx.get(attemptRef)).data() as (Attempt & { sharedCode?: string }) | undefined;
      if (!attempt || attempt.status !== 'final') throw fail('failed-precondition', 'no-verified-result');
      if (now.getTime() - Date.parse(`${attempt.dateKey}T00:00:00Z`) > LIFETIME_MS + DAY_MS) {
        throw fail('failed-precondition', 'result-too-old');
      }
      if (attempt.sharedCode) {
        const old = (await tx.get(ctx.db.collection('friendChallenges').doc(attempt.sharedCode))).data();
        if (old && old.expiresAt.toDate() > now) {
          return { code: attempt.sharedCode, expiresAt: old.expiresAt.toMillis(), score: attempt.score };
        }
      }
      if ((await tx.get(ref)).exists) return null; // A collision: draw again.
      const expiresAt = Timestamp.fromMillis(now.getTime() + LIFETIME_MS);
      tx.create(ref, {
        creatorUid: caller.uid,
        creatorName: profile.displayName,
        creatorAvatarId: profile.avatarId,
        creatorScore: attempt.score,
        creatorTimeMs: attempt.durationMs,
        dateKey: attempt.dateKey,
        puzzleIds: attempt.puzzleIds,
        scoringVersion: attempt.scoringVersion,
        createdAt: Timestamp.fromDate(now),
        expiresAt,
        expireAt: Timestamp.fromMillis(expiresAt.toMillis() + LIFETIME_MS),
        completions: 0,
      });
      tx.update(attemptRef, { sharedCode: code });
      return { code, expiresAt: expiresAt.toMillis(), score: attempt.score };
    });
    if (created) return created;
  }
  throw fail('unavailable', 'try-again');
}

/** What the holder of a code may see. The creator's uid is never returned. */
export async function getFriendChallenge(ctx: Ctx, caller: Caller, data: unknown) {
  const code = stringField(payload(data, ['code']), 'code', CODE_PATTERN);
  await ensureProfile(ctx, caller);
  await rateLimit(ctx, caller.uid, 'getFriendChallenge');
  const c = (await ctx.db.collection('friendChallenges').doc(code).get()).data();
  if (!c) throw fail('not-found', 'challenge-not-found');
  const now = ctx.now();
  const attempts = ctx.db.collection('challengeAttempts');
  const [daily, friend] = await Promise.all([
    attempts.doc(dailyAttemptId(caller.uid, c.dateKey)).get(),
    attempts.doc(friendAttemptId(caller.uid, code)).get(),
  ]);
  const mine = (friend.exists ? friend.data() : daily.data()) as Attempt | undefined;
  const expired = c.expiresAt.toDate() <= now;
  const isCreator = c.creatorUid === caller.uid;
  const next = isCreator
    ? 'own'
    : mine?.status === 'final'
      ? 'done'
      : c.dateKey === dateKeyFor(now)
        ? 'daily' // Play (or finish) today's Daily: it is the same set.
        : friend.exists
          ? 'friend'
          : daily.exists
            ? 'unfinished-daily' // Saw the puzzles that day but never finished.
            : expired
              ? 'expired'
              : 'friend';
  return {
    code,
    dateKey: c.dateKey as string,
    creatorName: c.creatorName as string,
    creatorAvatarId: c.creatorAvatarId as string,
    creatorScore: c.creatorScore as number,
    creatorTimeMs: c.creatorTimeMs as number,
    expiresAt: c.expiresAt.toMillis() as number,
    expired,
    completions: isCreator ? (c.completions as number) : null,
    next,
    myScore: mine?.status === 'final' ? mine.score : null,
  };
}
