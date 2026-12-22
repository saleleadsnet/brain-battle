import type { DocumentReference } from 'firebase-admin/firestore';
import { FieldValue, Timestamp } from 'firebase-admin/firestore';
import type { Caller, Ctx } from './context.ts';
import { activeProfile, ensureProfile, fail, payload, rateLimit, stringField } from './context.ts';
import { addDays, dateKeyFor, DAY_MS, parseDateKey } from './domain/days.ts';
import type { Outcome } from './domain/grading.ts';
import { evaluate, parseAnswer } from './domain/grading.ts';
import type { PublicPuzzle } from './domain/puzzle.ts';
import { toPublic } from './domain/puzzle.ts';
import { SCORING_VERSION } from './domain/scoring.ts';
import { dailyBoard, entryRef, prepareBoardWrites, rankOf } from './leaderboard.ts';
import type { Entry } from './leaderboard.ts';

/** An attempt that began before midnight may be finished this long after it. */
const CLOSE_GRACE_MS = 10 * 60_000;
/** A friend attempt on an earlier day's set stays open this long. */
const FRIEND_WINDOW_MS = DAY_MS;
export const CODE_PATTERN = /^[G-HJKMNP-TV-Z][0-9A-HJKMNP-TV-Z]{7}$/;

interface StoredAnswer {
  index: number;
  answer: unknown;
  clientMs: number;
  serverElapsedMs: number;
  receivedAt: Timestamp;
  outcome: Outcome;
}

export interface Attempt {
  uid: string;
  kind: 'daily' | 'friend';
  dateKey: string;
  challengeRef: string | null;
  status: 'started' | 'final';
  puzzleIds: string[];
  bankVersion: string;
  scoringVersion: number;
  serverStartedAt: Timestamp;
  closesAt: Timestamp;
  /** One server time per puzzle opened, in order. */
  puzzleStarts: Timestamp[];
  /** One entry per puzzle answered, in order. */
  answers: StoredAnswer[];
  flags: string[];
  score: number | null;
  accuracy: number | null;
  durationMs: number | null;
  submittedAt: Timestamp | null;
  idempotencyKey: string | null;
  expireAt: Timestamp;
}

export const dailyAttemptId = (uid: string, dateKey: string): string => `${uid}_${dateKey}`;
export const friendAttemptId = (uid: string, code: string): string => `${uid}_f_${code}`;

/**
 * Runs one play request. The useful ones are bounded by the game itself
 * (eleven per attempt), so they pay for no counter. Repeats and refusals are
 * not bounded by anything and count against a limit.
 */
async function play<T>(ctx: Ctx, caller: Caller, run: (repeated: () => void) => Promise<T>): Promise<T> {
  let repeats = false;
  let result: T;
  try {
    result = await run(() => {
      repeats = true;
    });
  } catch (e) {
    // A deleted player gets no new counter document.
    const reason = (e as { details?: { reason?: string } }).details?.reason;
    if (reason !== 'no-profile' && reason !== 'account-deleting') await rateLimit(ctx, caller.uid, 'repeat');
    throw e;
  }
  if (repeats) await rateLimit(ctx, caller.uid, 'repeat');
  return result;
}

const attemptRef = (ctx: Ctx, id: string): DocumentReference => ctx.db.collection('challengeAttempts').doc(id);

function view(ctx: Ctx, attemptId: string, a: Attempt) {
  return {
    attemptId,
    kind: a.kind,
    dateKey: a.dateKey,
    challengeCode: a.challengeRef,
    status: a.status,
    closed: a.status === 'started' && a.answers.length < a.puzzleIds.length && ctx.now() >= a.closesAt.toDate(),
    puzzleIds: a.puzzleIds,
    bankVersion: a.bankVersion,
    scoringVersion: a.scoringVersion,
    serverNow: ctx.now().getTime(),
    closesAt: a.closesAt.toMillis(),
    /** Puzzles opened so far; one more than `outcomes` while one is open. */
    opened: a.puzzleStarts.length,
    outcomes: a.answers.map((x) => x.outcome),
    score: a.score,
    accuracy: a.accuracy,
    totalTimeMs: a.durationMs,
  };
}

async function loadChallengeDay(ctx: Ctx, dateKey: string) {
  const doc = await ctx.db.collection('dailyChallenges').doc(dateKey).get();
  if (!doc.exists) throw fail('unavailable', 'no-challenge', 'no published set for this day');
  return doc.data() as { puzzleIds: string[]; bankVersion: string; scoringVersion: number; content: PublicPuzzle[] };
}

/**
 * Creates or resumes an attempt. `{dateKey}` plays today's Daily (one per
 * user and day: the document id is the lock); `{challengeCode}` plays the set
 * of an earlier day that a friend shared. Never returns puzzle content.
 */
export async function startAttempt(ctx: Ctx, caller: Caller, data: unknown) {
  const p = payload(data, ['dateKey', 'challengeCode']);
  if ((p.dateKey === undefined) === (p.challengeCode === undefined)) {
    throw fail('invalid-argument', 'bad-request', 'send dateKey or challengeCode');
  }
  await ensureProfile(ctx, caller);
  await rateLimit(ctx, caller.uid, 'startAttempt');
  const now = ctx.now();
  const today = dateKeyFor(now);

  let dateKey: string;
  let code: string | null = null;
  let id: string;
  let closesAt: number;
  if (p.challengeCode !== undefined) {
    code = stringField(p, 'challengeCode', CODE_PATTERN);
    const challenge = (await ctx.db.collection('friendChallenges').doc(code).get()).data();
    id = friendAttemptId(caller.uid, code);
    const mine = await attemptRef(ctx, id).get();
    if (mine.exists) return view(ctx, id, mine.data() as Attempt);
    if (!challenge) throw fail('not-found', 'challenge-not-found');
    if (challenge.expiresAt.toDate() <= now) throw fail('failed-precondition', 'challenge-expired');
    if (challenge.creatorUid === caller.uid) throw fail('failed-precondition', 'own-challenge');
    dateKey = challenge.dateKey as string;
    // Today's set must be played as the player's own Daily: a separate
    // attempt would be a free look at the puzzles.
    if (dateKey >= today) throw fail('failed-precondition', 'play-daily');
    if ((await attemptRef(ctx, dailyAttemptId(caller.uid, dateKey)).get()).exists) {
      throw fail('failed-precondition', 'already-played');
    }
    closesAt = now.getTime() + FRIEND_WINDOW_MS;
  } else {
    if (!parseDateKey(p.dateKey)) throw fail('invalid-argument', 'bad-request', 'bad dateKey');
    dateKey = p.dateKey as string;
    id = dailyAttemptId(caller.uid, dateKey);
    const mine = await attemptRef(ctx, id).get();
    if (mine.exists) return view(ctx, id, mine.data() as Attempt);
    if (dateKey !== today) throw fail('failed-precondition', 'wrong-day', `server day is ${today}`);
    closesAt = Date.parse(`${addDays(dateKey, 1)}T00:00:00Z`) + CLOSE_GRACE_MS;
  }

  const day = await loadChallengeDay(ctx, dateKey);
  const attempt: Attempt = {
    uid: caller.uid,
    kind: code ? 'friend' : 'daily',
    dateKey,
    challengeRef: code,
    status: 'started',
    puzzleIds: day.puzzleIds,
    bankVersion: day.bankVersion,
    scoringVersion: SCORING_VERSION,
    serverStartedAt: Timestamp.fromDate(now),
    closesAt: Timestamp.fromMillis(closesAt),
    puzzleStarts: [],
    answers: [],
    flags: [],
    score: null,
    accuracy: null,
    durationMs: null,
    submittedAt: null,
    idempotencyKey: null,
    expireAt: Timestamp.fromMillis(now.getTime() + 90 * DAY_MS),
  };
  return ctx.db.runTransaction(async (tx) => {
    await activeProfile(ctx, tx, caller.uid);
    const existing = await tx.get(attemptRef(ctx, id));
    if (existing.exists) return view(ctx, id, existing.data() as Attempt);
    tx.create(attemptRef(ctx, id), attempt);
    return view(ctx, id, attempt);
  });
}

const ATTEMPT_ID = /^[A-Za-z0-9_-]{5,200}$/;

function readIndex(p: Record<string, unknown>, count: number): number {
  const i = p.index;
  if (!Number.isInteger(i) || (i as number) < 0 || (i as number) >= count) {
    throw fail('invalid-argument', 'bad-request', 'bad index');
  }
  return i as number;
}

function ownAttempt(raw: FirebaseFirestore.DocumentData | undefined, caller: Caller): Attempt {
  // The same answer for "missing" and "someone else's", so ids can't be probed.
  if (!raw || raw.uid !== caller.uid) throw fail('not-found', 'attempt-not-found');
  return raw as Attempt;
}

/**
 * Opens puzzle [index]: starts its server clock and returns its content.
 * Puzzles open strictly in order, so nobody can read ahead before a clock
 * runs. Asking again returns the same start time.
 */
export const markPuzzleStart = (ctx: Ctx, caller: Caller, data: unknown) =>
  play(ctx, caller, (repeated) => markPuzzleStartOnce(ctx, caller, data, repeated));

async function markPuzzleStartOnce(ctx: Ctx, caller: Caller, data: unknown, repeated: () => void) {
  const p = payload(data, ['attemptId', 'index']);
  const ref = attemptRef(ctx, stringField(p, 'attemptId', ATTEMPT_ID));
  const { attempt, elapsedMs, index } = await ctx.db.runTransaction(async (tx) => {
    await activeProfile(ctx, tx, caller.uid);
    const a = ownAttempt((await tx.get(ref)).data(), caller);
    const i = readIndex(p, a.puzzleIds.length);
    const now = ctx.now();
    if (a.status !== 'started' || i !== a.answers.length) throw fail('failed-precondition', 'wrong-index');
    if (now >= a.closesAt.toDate()) throw fail('failed-precondition', 'attempt-closed');
    const started = a.puzzleStarts[i];
    if (started) {
      repeated();
      return { attempt: a, index: i, elapsedMs: now.getTime() - started.toMillis() };
    }
    tx.update(ref, { puzzleStarts: [...a.puzzleStarts, Timestamp.fromDate(now)] });
    return { attempt: a, index: i, elapsedMs: 0 };
  });
  const day = await loadChallengeDay(ctx, attempt.dateKey);
  const puzzle = day.content.find((x) => x.id === attempt.puzzleIds[index]);
  if (!puzzle) throw fail('internal', 'missing-puzzle');
  return { index, puzzle: toPublic(puzzle), elapsedMs };
}

/**
 * Locks the answer to puzzle [index] at the server's time of arrival and
 * grades it against the server-only key. The first answer counts: sending
 * again (a retry after a lost reply, or a second try) returns the stored
 * outcome. The reply never contains the correct answer.
 */
export const submitAnswer = (ctx: Ctx, caller: Caller, data: unknown) =>
  play(ctx, caller, (repeated) => submitAnswerOnce(ctx, caller, data, repeated));

async function submitAnswerOnce(ctx: Ctx, caller: Caller, data: unknown, repeated: () => void) {
  const receivedAt = ctx.now();
  const p = payload(data, ['attemptId', 'index', 'answer', 'clientMs']);
  const ref = attemptRef(ctx, stringField(p, 'attemptId', ATTEMPT_ID));
  if (!Number.isInteger(p.clientMs) || (p.clientMs as number) < 0 || (p.clientMs as number) > DAY_MS) {
    throw fail('invalid-argument', 'bad-request', 'bad clientMs');
  }
  const clientMs = p.clientMs as number;
  const peek = ownAttempt((await ref.get()).data(), caller);
  const index = readIndex(p, peek.puzzleIds.length);
  const stored = peek.answers[index];
  if (stored) {
    repeated();
    return { index, outcome: stored.outcome };
  }

  const puzzleId = peek.puzzleIds[index]!;
  const [day, key] = await Promise.all([
    loadChallengeDay(ctx, peek.dateKey),
    ctx.db.collection('puzzleAnswers').doc(puzzleId).get(),
  ]);
  const puzzle = day.content.find((x) => x.id === puzzleId);
  if (!puzzle || !key.exists) throw fail('internal', 'missing-puzzle');
  // null = the player's time ran out.
  const answer = p.answer === null ? null : parseAnswer(puzzle, p.answer);
  if (p.answer !== null && answer === null) throw fail('invalid-argument', 'bad-answer');

  return ctx.db.runTransaction(async (tx) => {
    await activeProfile(ctx, tx, caller.uid);
    const a = ownAttempt((await tx.get(ref)).data(), caller);
    const already = a.answers[index];
    if (already) return { index, outcome: already.outcome };
    const started = a.puzzleStarts[index];
    if (a.status !== 'started' || index !== a.answers.length || !started) {
      throw fail('failed-precondition', 'wrong-index');
    }
    if (receivedAt >= a.closesAt.toDate()) throw fail('failed-precondition', 'attempt-closed');
    const serverElapsedMs = Math.max(0, receivedAt.getTime() - started.toMillis());
    const { outcome, flags } = evaluate(puzzle, key.get('accepted') as string[], {
      answer,
      clientMs,
      serverElapsedMs,
    });
    const entry: StoredAnswer = {
      index,
      answer,
      clientMs,
      serverElapsedMs,
      receivedAt: Timestamp.fromDate(receivedAt),
      outcome,
    };
    tx.update(ref, {
      answers: [...a.answers, entry],
      ...(flags.length > 0 && { flags: [...a.flags, ...flags.map((f) => `${f}:${index}`)] }),
    });
    return { index, outcome };
  });
}

/**
 * Finalises the attempt from the answers the server already holds. The
 * client sends no score, answers or times here. A repeat with the same key
 * returns the stored result; another key is refused.
 */
export const submitAttempt = (ctx: Ctx, caller: Caller, data: unknown) =>
  play(ctx, caller, (repeated) => submitAttemptOnce(ctx, caller, data, repeated));

async function submitAttemptOnce(ctx: Ctx, caller: Caller, data: unknown, repeated: () => void) {
  const p = payload(data, ['attemptId', 'idempotencyKey']);
  const id = stringField(p, 'attemptId', ATTEMPT_ID);
  const key = stringField(p, 'idempotencyKey', /^[A-Za-z0-9_-]{16,64}$/);
  const ref = attemptRef(ctx, id);
  const final = await ctx.db.runTransaction(async (tx) => {
    const profile = await activeProfile(ctx, tx, caller.uid);
    const a = ownAttempt((await tx.get(ref)).data(), caller);
    if (a.status === 'final') {
      if (a.idempotencyKey !== key) throw fail('already-exists', 'already-submitted');
      repeated();
      return a;
    }
    if (a.answers.length < a.puzzleIds.length) throw fail('failed-precondition', 'incomplete');
    const outcomes = a.answers.map((x) => x.outcome);
    const result = {
      status: 'final' as const,
      idempotencyKey: key,
      score: outcomes.reduce((s, o) => s + o.base + o.speed, 0),
      accuracy: outcomes.filter((o) => !o.timedOut && o.cNum === o.cDen).length,
      durationMs: outcomes.reduce((s, o) => s + o.timeMs, 0),
      submittedAt: Timestamp.fromDate(ctx.now()),
    };
    const writeBoards =
      a.kind === 'daily'
        ? await prepareBoardWrites(ctx, tx, {
            uid: caller.uid,
            dateKey: a.dateKey,
            profile,
            score: result.score,
            totalTimeMs: result.durationMs,
            submittedAt: result.submittedAt,
          })
        : null;
    const challengeRef = a.challengeRef ? ctx.db.collection('friendChallenges').doc(a.challengeRef) : null;
    const challengeExists = challengeRef ? (await tx.get(challengeRef)).exists : false;
    tx.update(ref, { ...result, expireAt: Timestamp.fromMillis(ctx.now().getTime() + 90 * DAY_MS) });
    writeBoards?.();
    if (challengeRef && challengeExists) tx.update(challengeRef, { completions: FieldValue.increment(1) });
    return { ...a, ...result };
  });
  const board = dailyBoard(final.dateKey);
  const entry =
    final.kind === 'daily' ? ((await entryRef(ctx, board, caller.uid).get()).data() as Entry | undefined) : undefined;
  return { ...view(ctx, id, final), rank: entry ? await rankOf(ctx, board, entry) : null };
}
