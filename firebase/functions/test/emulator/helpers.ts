// Handlers run against the real Firestore emulator with a test clock.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { deleteApp, initializeApp } from 'firebase-admin/app';
import type { Auth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { markPuzzleStart, startAttempt, submitAnswer, submitAttempt } from '../../src/attempts.ts';
import './indexes.ts';
import type { Caller, Ctx } from '../../src/context.ts';
import { displayMs } from '../../src/domain/puzzle.ts';
import { writePool } from '../../src/pool.ts';
import { publishDailyChallenges } from '../../src/publish.ts';

if (!process.env.FIRESTORE_EMULATOR_HOST) throw new Error('Run through `firebase emulators:exec`');
export const PROJECT = 'demo-brain-battle';
export const app = initializeApp({ projectId: PROJECT });
export const db = getFirestore(app);
export const testPool = JSON.parse(
  readFileSync(new URL('../../testdata/competitive_pool.test.json', import.meta.url), 'utf8'),
);
export const answers = new Map<string, string[]>(testPool.puzzles.map((p: any) => [p.id, p.accepted]));

export async function clear(): Promise<void> {
  const url = `http://${process.env.FIRESTORE_EMULATOR_HOST}/emulator/v1/projects/${PROJECT}/databases/(default)/documents`;
  assert.equal((await fetch(url, { method: 'DELETE' })).status, 200);
}

export const close = () => deleteApp(app);

/** A server with a clock the test controls and a list of deleted users. */
export class World implements Ctx {
  db = db;
  time: number;
  deleted = new Set<string>();
  auth = {
    getUser: async (uid: string) => {
      if (this.deleted.has(uid)) throw Object.assign(new Error('gone'), { code: 'auth/user-not-found' });
      return { uid };
    },
    deleteUser: async (uid: string) => {
      if (this.deleted.has(uid)) throw Object.assign(new Error('gone'), { code: 'auth/user-not-found' });
      this.deleted.add(uid);
    },
  } as unknown as Auth;

  constructor(start = '2027-03-10T12:00:00Z') {
    this.time = Date.parse(start);
  }
  now = () => new Date(this.time);
  advance(ms: number) {
    this.time += ms;
  }
  set(iso: string) {
    this.time = Date.parse(iso);
  }
  /** Loads the test pool and publishes, as the scheduler does. */
  async seed() {
    await writePool(db, testPool);
    await publishDailyChallenges(this);
  }
}

export const guest = (uid: string): Caller => ({ uid, provider: 'anonymous' });
export const google = (uid: string): Caller => ({ uid, provider: 'google' });
export const KEY = 'idempotency-key-0001';

/** The right answer, or a wrong one, for a puzzle as the app sees it. */
export function answerFor(p: any, correct = true): any {
  const accepted = answers.get(p.id)!;
  switch (p.answerFormat) {
    case 'mcq':
      return { kind: 'choice', option: correct ? accepted[0] : p.options.find((o: string) => o !== accepted[0]) };
    case 'single_tap':
      return { kind: 'tap', cell: correct ? Number(accepted[0]) : (Number(accepted[0]) + 1) % 9 };
    case 'multi_select':
      return { kind: 'multi', cells: correct ? accepted.map(Number) : [1, 2] };
    default:
      return { kind: 'reaction', trialsMs: p.content.delaysMs.map(() => (correct ? 300 : null)) };
  }
}

/** Opens and answers one puzzle, letting [answerMs] pass on the server. */
export async function playOne(w: World, who: Caller, attemptId: string, index: number, o: { correct?: boolean; answerMs?: number } = {}) {
  const { puzzle } = await markPuzzleStart(w, who, { attemptId, index });
  const answerMs = puzzle.answerFormat === 'reaction' ? 15_000 : (o.answerMs ?? 5_000);
  w.advance(displayMs(puzzle) + answerMs);
  return submitAnswer(w, who, { attemptId, index, answer: answerFor(puzzle, o.correct ?? true), clientMs: answerMs });
}

export async function playDaily(w: World, who: Caller, o: { wrong?: number; answerMs?: number; key?: string } = {}) {
  const { attemptId } = await startAttempt(w, who, { dateKey: w.now().toISOString().slice(0, 10) });
  for (let i = 0; i < 5; i++) await playOne(w, who, attemptId, i, { correct: i >= (o.wrong ?? 0), answerMs: o.answerMs });
  return submitAttempt(w, who, { attemptId, idempotencyKey: o.key ?? KEY });
}

/** Asserts that [run] fails with an HttpsError carrying [reason]. */
export async function rejects(run: Promise<unknown>, reason: string): Promise<void> {
  await assert.rejects(run, (e: any) => {
    assert.equal(e.details?.reason, reason, `expected ${reason}, got ${e}`);
    return true;
  });
}
