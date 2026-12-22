import type { Firestore } from 'firebase-admin/firestore';
import type { FullPuzzle } from './domain/puzzle.ts';
import { contentKey, toPublic, validatePuzzle } from './domain/puzzle.ts';
import { SCORING_VERSION } from './domain/scoring.ts';

export interface Pool {
  bankVersion: string;
  puzzles: FullPuzzle[];
}

/** Every problem in [pool]; [publicBanks] are the banks shipped in the app. */
export function checkPool(pool: Pool, publicBanks: { puzzles: any[] }[]): string[] {
  const issues = pool.puzzles.flatMap(validatePuzzle);
  if (typeof pool.bankVersion !== 'string' || pool.bankVersion === '') issues.push('missing bankVersion');
  if (issues.length > 0) return issues;
  const ids = new Set<string>();
  const content = new Map<string, string>();
  for (const b of publicBanks) for (const p of b.puzzles) content.set(contentKey(p), p.id);
  for (const p of pool.puzzles) {
    if (ids.has(p.id)) issues.push(`${p.id}: duplicate id`);
    ids.add(p.id);
    const twin = content.get(contentKey(p));
    if (twin) issues.push(`${p.id}: same content as ${twin}`);
    content.set(contentKey(p), p.id);
  }
  return issues;
}

/**
 * Adds or updates puzzles. The content and its answer live in different
 * collections, so handling a puzzle never means handling its answer.
 * `lastUsed` of a puzzle already in the pool is kept.
 */
export async function writePool(db: Firestore, pool: Pool): Promise<void> {
  const refs = pool.puzzles.map((p) => db.collection('competitivePuzzles').doc(p.id));
  const existing = await db.getAll(...refs);
  const writer = db.bulkWriter();
  const writes = pool.puzzles.flatMap((p, i) => {
    const old = existing[i]!;
    return [
      writer.set(refs[i]!, {
        ...toPublic(p),
        bankVersion: pool.bankVersion,
        lastUsed: old.exists ? old.get('lastUsed') : '',
      }),
      writer.set(db.collection('puzzleAnswers').doc(p.id), {
        accepted: p.accepted,
        explanation: p.explanation,
        rev: p.rev,
        scoringVersion: SCORING_VERSION,
      }),
    ];
  });
  // Every write is awaited, so that a failed one stops the import.
  await Promise.all([...writes, writer.close()]);
}
