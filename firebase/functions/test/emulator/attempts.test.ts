import assert from 'node:assert/strict';
import { after, beforeEach, describe, test } from 'node:test';
import { markPuzzleStart, startAttempt, submitAnswer, submitAttempt } from '../../src/attempts.ts';
import { publishDailyChallenges } from '../../src/publish.ts';
import { answerFor, clear, close, db, guest, KEY, playDaily, playOne, rejects, World } from './helpers.ts';

const DAY = '2027-03-10'; // a Wednesday
const ann = guest('ann');
const bob = guest('bob');
let w: World;

beforeEach(async () => {
  await clear();
  w = new World();
  await w.seed();
});
after(close);

const attemptDoc = async (id: string) => (await db.doc(`challengeAttempts/${id}`).get()).data()!;

describe('verified Daily', () => {
  test('a full game is scored by the server and reaches both boards', async () => {
    const r = await playDaily(w, ann);
    // 5 right, each 5 s (inside every par); reactions of 300 ms.
    const reaction = 100 + Math.floor((100 * 5 * 500) / (5 * 550));
    assert.equal(r.score, 800 + reaction);
    assert.deepEqual([r.status, r.accuracy, r.totalTimeMs, r.rank], ['final', 5, 4 * 5_000 + 300, 1]);
    const daily = (await db.doc(`leaderboards/daily_${DAY}/entries/ann`).get()).data()!;
    const weekly = (await db.doc('leaderboards/weekly_2027-W10/entries/ann').get()).data()!;
    assert.deepEqual([daily.score, weekly.score], [r.score, r.score]);
    assert.deepEqual(Object.keys(daily).sort(), ['avatarId', 'displayName', 'expireAt', 'score', 'submittedAt', 'totalTimeMs']);
    assert.equal(daily.expireAt.toDate().toISOString(), '2027-04-10T00:00:00.000Z');
    assert.equal(weekly.expireAt.toDate().toISOString(), '2027-06-07T00:00:00.000Z');
  });

  test('no reply ever contains an answer key or explanation', async () => {
    const replies: unknown[] = [];
    const a = await startAttempt(w, ann, { dateKey: DAY });
    replies.push(a);
    for (let i = 0; i < 5; i++) {
      const m = await markPuzzleStart(w, ann, { attemptId: a.attemptId, index: i });
      w.advance(20_000);
      replies.push(m, await submitAnswer(w, ann, { attemptId: a.attemptId, index: i, answer: null, clientMs: 1 }));
    }
    replies.push(await submitAttempt(w, ann, { attemptId: a.attemptId, idempotencyKey: KEY }));
    const text = JSON.stringify(replies);
    assert.equal(/accepted|explanation|Test puzzle/.test(text), false);
    assert.equal(/prompt|content/.test(JSON.stringify(a)), false, 'startAttempt must not leak content');
  });

  test('two players get the same five puzzles', async () => {
    const a = await startAttempt(w, ann, { dateKey: DAY });
    const b = await startAttempt(w, bob, { dateKey: DAY });
    assert.deepEqual(a.puzzleIds, b.puzzleIds);
    assert.equal(a.puzzleIds.length, 5);
  });

  test('client-sent scores and unknown fields are refused', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await rejects(submitAttempt(w, ann, { attemptId, idempotencyKey: KEY, score: 1000 }), 'bad-request');
    await rejects(startAttempt(w, ann, { dateKey: DAY, uid: 'bob' }), 'bad-request');
    for (const bad of [null, [], 'x', 5, {}]) await rejects(startAttempt(w, ann, bad), 'bad-request');
  });

  test('wrong answers and timeouts score zero', async () => {
    const r = await playDaily(w, ann, { wrong: 5 });
    assert.deepEqual([r.score, r.accuracy], [0, 0]);
  });
});

describe('tampering', () => {
  test('puzzles open only in order and only after the previous answer', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await rejects(markPuzzleStart(w, ann, { attemptId, index: 1 }), 'wrong-index');
    await markPuzzleStart(w, ann, { attemptId, index: 0 });
    await rejects(markPuzzleStart(w, ann, { attemptId, index: 1 }), 'wrong-index');
    for (const index of [-1, 5, 1.5, '0', null]) await rejects(markPuzzleStart(w, ann, { attemptId, index }), 'bad-request');
  });

  test('an answer needs an opened puzzle', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await rejects(submitAnswer(w, ann, { attemptId, index: 0, answer: null, clientMs: 0 }), 'wrong-index');
    await rejects(submitAnswer(w, ann, { attemptId, index: 3, answer: null, clientMs: 0 }), 'wrong-index');
  });

  test('a forged fast time is raised to the time the server saw', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await playOne(w, ann, attemptId, 0);
    const { puzzle } = await markPuzzleStart(w, ann, { attemptId, index: 1 });
    w.advance(33_000);
    const r = await submitAnswer(w, ann, { attemptId, index: 1, answer: answerFor(puzzle), clientMs: 1 });
    assert.equal(r.outcome.timeMs, 30_000);
    assert.deepEqual((await attemptDoc(attemptId)).flags, ['timing_raised:1']);
  });

  test('reopening a puzzle does not restart its clock', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await markPuzzleStart(w, ann, { attemptId, index: 0 });
    w.advance(9_000);
    const again = await markPuzzleStart(w, ann, { attemptId, index: 0 });
    assert.equal(again.elapsedMs, 9_000);
  });

  test('the first answer is final; a second try returns the first outcome', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    const first = await playOne(w, ann, attemptId, 0, { correct: false });
    const p = (await db.doc(`dailyChallenges/${DAY}`).get()).get('content')[0];
    const second = await submitAnswer(w, ann, { attemptId, index: 0, answer: answerFor(p), clientMs: 1 });
    assert.deepEqual(second, first);
    assert.equal(second.outcome.base, 0);
    assert.equal((await attemptDoc(attemptId)).answers.length, 1);
  });

  test('malformed answers are refused and leave the puzzle open', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await markPuzzleStart(w, ann, { attemptId, index: 0 });
    for (const answer of [{ kind: 'choice', option: 'zzz' }, 'x', { kind: 'reaction', trialsMs: [1] }, undefined]) {
      await rejects(submitAnswer(w, ann, { attemptId, index: 0, answer, clientMs: 5 }), 'bad-answer');
    }
    for (const clientMs of [-1, 1.5, '5', null, 1e12]) {
      await rejects(submitAnswer(w, ann, { attemptId, index: 0, answer: null, clientMs }), 'bad-request');
    }
    assert.equal((await attemptDoc(attemptId)).answers.length, 0);
  });

  test('nobody can touch another player\'s attempt', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await startAttempt(w, bob, { dateKey: DAY });
    await rejects(markPuzzleStart(w, bob, { attemptId, index: 0 }), 'attempt-not-found');
    await rejects(submitAnswer(w, bob, { attemptId, index: 0, answer: null, clientMs: 0 }), 'attempt-not-found');
    await rejects(submitAttempt(w, bob, { attemptId, idempotencyKey: KEY }), 'attempt-not-found');
    await rejects(submitAttempt(w, bob, { attemptId: 'nope_nope', idempotencyKey: KEY }), 'attempt-not-found');
    await rejects(submitAttempt(w, bob, { attemptId: '../users/ann', idempotencyKey: KEY }), 'bad-request');
  });

  test('an unfinished attempt cannot be finalised', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await playOne(w, ann, attemptId, 0);
    await rejects(submitAttempt(w, ann, { attemptId, idempotencyKey: KEY }), 'incomplete');
    assert.equal((await db.doc(`leaderboards/daily_${DAY}/entries/ann`).get()).exists, false);
  });
});

describe('duplicates and replay', () => {
  test('the same key returns the stored result and counts once', async () => {
    const first = await playDaily(w, ann);
    w.advance(5_000);
    const again = await submitAttempt(w, ann, { attemptId: first.attemptId, idempotencyKey: KEY });
    assert.deepEqual({ ...again, serverNow: 0 }, { ...first, serverNow: 0 });
    assert.equal((await db.doc('leaderboards/weekly_2027-W10/entries/ann').get()).get('score'), first.score);
  });
  test('another key is refused', async () => {
    const { attemptId } = await playDaily(w, ann);
    await rejects(submitAttempt(w, ann, { attemptId, idempotencyKey: 'another-key-0000002' }), 'already-submitted');
  });
  test('eight simultaneous submissions count once', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    for (let i = 0; i < 5; i++) await playOne(w, ann, attemptId, i);
    const results = await Promise.all(
      Array.from({ length: 8 }, () => submitAttempt(w, ann, { attemptId, idempotencyKey: KEY })),
    );
    assert.equal(new Set(results.map((r) => r.score)).size, 1);
    assert.equal((await db.doc('leaderboards/weekly_2027-W10/entries/ann').get()).get('score'), results[0]!.score);
  });
  test('simultaneous starts create one attempt', async () => {
    const all = await Promise.all(Array.from({ length: 5 }, () => startAttempt(w, ann, { dateKey: DAY })));
    assert.equal(new Set(all.map((a) => a.attemptId)).size, 1);
    assert.equal((await db.collection('challengeAttempts').get()).size, 1);
  });
  test('a finished day cannot be played again', async () => {
    const first = await playDaily(w, ann, { wrong: 3 });
    const again = await startAttempt(w, ann, { dateKey: DAY });
    assert.deepEqual([again.status, again.score], ['final', first.score]);
    await rejects(markPuzzleStart(w, ann, { attemptId: again.attemptId, index: 0 }), 'wrong-index');
  });
});

describe('interruption', () => {
  test('starting again resumes with the stored answers', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await playOne(w, ann, attemptId, 0);
    await playOne(w, ann, attemptId, 1, { correct: false });
    await markPuzzleStart(w, ann, { attemptId, index: 2 });
    const r = await startAttempt(w, ann, { dateKey: DAY });
    assert.deepEqual([r.status, r.opened, r.outcomes.length, r.outcomes[1]!.base], ['started', 3, 2, 0]);
  });
});

describe('UTC reset', () => {
  test('only the server\'s current day can be started', async () => {
    for (const dateKey of ['2027-03-09', '2027-03-11', '2030-01-01']) {
      await rejects(startAttempt(w, ann, { dateKey }), 'wrong-day');
    }
    await rejects(startAttempt(w, ann, { dateKey: '2027-02-30' }), 'bad-request');
  });
  test('the day turns at 00:00:00.000 UTC', async () => {
    w.set('2027-03-10T23:59:59.999Z');
    await rejects(startAttempt(w, ann, { dateKey: '2027-03-11' }), 'wrong-day');
    w.set('2027-03-11T00:00:00.000Z');
    assert.equal((await startAttempt(w, ann, { dateKey: '2027-03-11' })).status, 'started');
    await rejects(startAttempt(w, bob, { dateKey: '2027-03-10' }), 'wrong-day');
  });
  test('a game started before midnight may finish within ten minutes, on its own day', async () => {
    w.set('2027-03-10T23:59:00Z');
    const r = await playDaily(w, ann, { answerMs: 20_000 });
    assert.equal(w.now().toISOString().slice(0, 10), '2027-03-11');
    assert.equal(r.dateKey, DAY);
    assert.ok((await db.doc(`leaderboards/daily_${DAY}/entries/ann`).get()).exists);
  });
  test('after that the attempt is closed, but complete answers can still be finalised', async () => {
    w.set('2027-03-10T23:50:00Z');
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    for (let i = 0; i < 5; i++) await playOne(w, ann, attemptId, i);
    const other = await startAttempt(w, bob, { dateKey: DAY });
    w.set('2027-03-11T00:10:00Z');
    await rejects(markPuzzleStart(w, bob, { attemptId: other.attemptId, index: 0 }), 'attempt-closed');
    assert.equal((await startAttempt(w, bob, { dateKey: DAY })).closed, true);
    w.set('2027-03-12T09:00:00Z');
    assert.equal((await submitAttempt(w, ann, { attemptId, idempotencyKey: KEY })).status, 'final');
  });
  test('the weekly board adds up the days of one ISO week and starts again on Monday', async () => {
    const wed = await playDaily(w, ann);
    w.set('2027-03-14T12:00:00Z'); // Sunday
    await publishDailyChallenges(w);
    const sun = await playDaily(w, ann, { wrong: 2 });
    w.set('2027-03-15T12:00:00Z'); // Monday
    const mon = await playDaily(w, ann);
    const week = async (k: string) => (await db.doc(`leaderboards/weekly_${k}/entries/ann`).get()).get('score');
    assert.equal(await week('2027-W10'), wed.score! + sun.score!);
    assert.equal(await week('2027-W11'), mon.score);
  });
});

describe('publishing', () => {
  test('writes today and two days ahead once, without answers', async () => {
    const days = await db.collection('dailyChallenges').get();
    assert.deepEqual(days.docs.map((d) => d.id), ['2027-03-10', '2027-03-11', '2027-03-12']);
    assert.equal(/accepted|explanation/.test(JSON.stringify(days.docs.map((d) => d.data()))), false);
    const before = JSON.stringify(days.docs[0]!.data());
    assert.deepEqual(await publishDailyChallenges(w), []);
    assert.equal(JSON.stringify((await days.docs[0]!.ref.get()).data()), before);
  });
  test('uses the day\'s difficulty and does not repeat while others are unused', async () => {
    const day = async (k: string) => (await db.doc(`dailyChallenges/${k}`).get()).data()!;
    const [wed, thu] = [await day('2027-03-10'), await day('2027-03-11')];
    assert.ok(wed.content.every((p: any) => p.difficulty === 2));
    assert.equal(wed.puzzleIds.filter((id: string) => thu.puzzleIds.includes(id)).length, 0);
  });
  test('without a published set the app is told so and can play offline', async () => {
    w.set('2027-05-01T00:00:00Z');
    await rejects(startAttempt(w, ann, { dateKey: '2027-05-01' }), 'no-challenge');
    assert.equal((await db.collection('challengeAttempts').get()).size, 0);
  });
});

test('starting attempts is rate limited', async () => {
  for (let i = 0; i < 60; i++) await startAttempt(w, ann, { dateKey: DAY });
  await rejects(startAttempt(w, ann, { dateKey: DAY }), 'rate-limited');
  await startAttempt(w, bob, { dateKey: DAY });
  w.advance(3_600_000);
  await startAttempt(w, ann, { dateKey: DAY });
});

test('repeats and refusals of play requests are rate limited, a normal game is not counted', async () => {
  w.set('2027-03-10T12:00:00Z');
  const game = await playDaily(w, ann);
  assert.equal((await db.doc('rateLimits/ann').get()).get('repeat'), undefined);
  const { attemptId } = game;
  for (let i = 0; i < 120; i++) {
    if (i % 2) await submitAnswer(w, ann, { attemptId, index: 0, answer: null, clientMs: 1 });
    else await rejects(markPuzzleStart(w, ann, { attemptId, index: 9 }), 'bad-request');
  }
  await rejects(submitAnswer(w, ann, { attemptId, index: 0, answer: null, clientMs: 1 }), 'rate-limited');
  await rejects(submitAttempt(w, ann, { attemptId, idempotencyKey: KEY }), 'rate-limited');
  w.advance(3_600_000);
  assert.equal((await submitAttempt(w, ann, { attemptId, idempotencyKey: KEY })).score, game.score);
});
