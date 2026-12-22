import type { DocumentReference } from 'firebase-admin/firestore';
import { Timestamp } from 'firebase-admin/firestore';
import type { Ctx } from './context.ts';
import { addDays, dateKeyFor, difficultyFor } from './domain/days.ts';
import type { Category, PublicPuzzle } from './domain/puzzle.ts';
import { CATEGORIES, toPublic } from './domain/puzzle.ts';
import { SCORING_VERSION } from './domain/scoring.ts';

/** A competitive puzzle on the server; `lastUsed` is '' until it was used. */
type PoolPuzzle = PublicPuzzle & { lastUsed: string; bankVersion: string };

/**
 * Writes today's set if it is missing and the next two days. A published day
 * is never rewritten. Returns the days created.
 */
export async function publishDailyChallenges(ctx: Ctx): Promise<string[]> {
  const today = dateKeyFor(ctx.now());
  const created: string[] = [];
  for (const offset of [0, 1, 2]) {
    const key = addDays(today, offset);
    if (await publishDay(ctx, key)) created.push(key);
  }
  return created;
}

async function publishDay(ctx: Ctx, dateKey: string): Promise<boolean> {
  const { db } = ctx;
  const ref = db.collection('dailyChallenges').doc(dateKey);
  const { preferred, band } = difficultyFor(dateKey);
  return db.runTransaction(async (tx) => {
    if ((await tx.get(ref)).exists) return false;

    // The least recently used puzzle of the day's difficulty, then of the
    // allowed band, then any: the same order as the offline Daily (D-28).
    const pick = async (category: Category): Promise<{ ref: DocumentReference; puzzle: PoolPuzzle }> => {
      const pool = db.collection('competitivePuzzles').where('category', '==', category);
      const queries = [
        pool.where('difficulty', '==', preferred),
        ...band.filter((d) => d !== preferred).map((d) => pool.where('difficulty', '==', d)),
        pool,
      ];
      for (const q of queries) {
        const doc = (await tx.get(q.orderBy('lastUsed').limit(1))).docs[0];
        if (doc) return { ref: doc.ref, puzzle: doc.data() as PoolPuzzle };
      }
      throw new Error(`The competitive pool has no ${category} puzzle`);
    };
    const picked = [];
    for (const c of CATEGORIES) picked.push(await pick(c));

    tx.create(ref, {
      puzzleIds: picked.map((p) => p.puzzle.id),
      content: picked.map((p) => toPublic(p.puzzle)),
      scoringVersion: SCORING_VERSION,
      bankVersion: picked[0]!.puzzle.bankVersion,
      startsAt: Timestamp.fromDate(new Date(`${dateKey}T00:00:00Z`)),
      endsAt: Timestamp.fromDate(new Date(`${addDays(dateKey, 1)}T00:00:00Z`)),
    });
    for (const p of picked) tx.update(p.ref, { lastUsed: dateKey });
    return true;
  });
}
