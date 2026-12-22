import type { DocumentReference, Transaction } from 'firebase-admin/firestore';
import { Timestamp } from 'firebase-admin/firestore';
import type { Caller, Ctx, Profile } from './context.ts';
import { ensureProfile, fail, payload, rateLimit } from './context.ts';
import { addDays, dateKeyFor, DAY_MS, isoWeekEnd, isoWeekKey } from './domain/days.ts';

export const dailyBoard = (dateKey: string): string => `daily_${dateKey}`;
export const weeklyBoard = (dateKey: string): string => `weekly_${isoWeekKey(dateKey)}`;

export interface Entry {
  displayName: string;
  avatarId: string;
  score: number;
  totalTimeMs: number;
  submittedAt: Timestamp;
}

export function entryRef(ctx: Ctx, board: string, uid: string): DocumentReference {
  return ctx.db.collection('leaderboards').doc(board).collection('entries').doc(uid);
}

/**
 * Adds a verified Daily to both boards. Runs in the transaction that turns
 * the attempt from `started` to `final`, which happens once, so a day can
 * never be counted twice. Returns the write step because Firestore wants
 * every read before the first write.
 */
export async function prepareBoardWrites(
  ctx: Ctx,
  tx: Transaction,
  p: { uid: string; dateKey: string; profile: Profile; score: number; totalTimeMs: number; submittedAt: Timestamp },
): Promise<() => void> {
  const weekly = entryRef(ctx, weeklyBoard(p.dateKey), p.uid);
  const before = (await tx.get(weekly)).data() as Entry | undefined;
  const common = {
    displayName: p.profile.displayName,
    avatarId: p.profile.avatarId,
    submittedAt: p.submittedAt,
  };
  return () => {
    tx.set(entryRef(ctx, dailyBoard(p.dateKey), p.uid), {
      ...common,
      score: p.score,
      totalTimeMs: p.totalTimeMs,
      expireAt: Timestamp.fromMillis(Date.parse(`${addDays(p.dateKey, 1)}T00:00:00Z`) + 30 * DAY_MS),
    });
    tx.set(weekly, {
      ...common,
      score: (before?.score ?? 0) + p.score,
      totalTimeMs: (before?.totalTimeMs ?? 0) + p.totalTimeMs,
      expireAt: Timestamp.fromMillis(isoWeekEnd(p.dateKey).getTime() + 84 * DAY_MS),
    });
  };
}

/** 1-based rank: higher score, then lower time, then earlier submission. */
export async function rankOf(ctx: Ctx, board: string, e: Entry): Promise<number> {
  const entries = ctx.db.collection('leaderboards').doc(board).collection('entries');
  const tied = entries.where('score', '==', e.score);
  const counts = await Promise.all([
    entries.where('score', '>', e.score).count().get(),
    tied.where('totalTimeMs', '<', e.totalTimeMs).count().get(),
    tied.where('totalTimeMs', '==', e.totalTimeMs).where('submittedAt', '<', e.submittedAt).count().get(),
  ]);
  return 1 + counts.reduce((sum, c) => sum + c.data().count, 0);
}

/** The caller's own row on today's or this week's board. */
export async function getMyRank(ctx: Ctx, caller: Caller, data: unknown) {
  const { period } = payload(data, ['period']);
  if (period !== 'daily' && period !== 'weekly') throw fail('invalid-argument', 'bad-request', 'bad period');
  await ensureProfile(ctx, caller);
  await rateLimit(ctx, caller.uid, 'getMyRank');
  const today = dateKeyFor(ctx.now());
  const board = period === 'daily' ? dailyBoard(today) : weeklyBoard(today);
  const entry = (await entryRef(ctx, board, caller.uid).get()).data() as Entry | undefined;
  if (!entry) return { board, entry: null };
  return {
    board,
    entry: {
      rank: await rankOf(ctx, board, entry),
      displayName: entry.displayName,
      avatarId: entry.avatarId,
      score: entry.score,
      totalTimeMs: entry.totalTimeMs,
    },
  };
}
