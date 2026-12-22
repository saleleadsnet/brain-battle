import assert from 'node:assert/strict';
import { after, beforeEach, describe, test } from 'node:test';
import { startAttempt, submitAttempt } from '../../src/attempts.ts';
import { createFriendChallenge, getFriendChallenge } from '../../src/challenges.ts';
import { getMyRank } from '../../src/leaderboard.ts';
import { deleteAccount, syncProgress, updateProfile } from '../../src/profile.ts';
import { clear, close, db, google, guest, KEY, playDaily, playOne, rejects, World } from './helpers.ts';

const DAY = '2027-03-10';
const ann = guest('ann');
const bob = guest('bob');
let w: World;

beforeEach(async () => {
  await clear();
  w = new World();
  await w.seed();
});
after(close);

describe('ranking', () => {
  test('higher score, then less time, then earlier submission', async () => {
    const order = async () => {
      const q = db.collection(`leaderboards/daily_${DAY}/entries`);
      const s = await q.orderBy('score', 'desc').orderBy('totalTimeMs').orderBy('submittedAt').get();
      return s.docs.map((d) => d.id);
    };
    await playDaily(w, guest('low'), { wrong: 2 });
    await playDaily(w, guest('slow'), { answerMs: 5_500 }); // Same score as "first": both inside par.
    await playDaily(w, guest('first'));
    await playDaily(w, guest('second'));
    assert.deepEqual(await order(), ['first', 'second', 'slow', 'low']);
    const ranks = [];
    for (const uid of await order()) ranks.push((await getMyRank(w, guest(uid), { period: 'daily' })).entry!.rank);
    assert.deepEqual(ranks, [1, 2, 3, 4]);
  });
  test('a player without a verified score has no entry', async () => {
    await playDaily(w, ann);
    for (const period of ['daily', 'weekly']) assert.equal((await getMyRank(w, bob, { period })).entry, null);
    await rejects(getMyRank(w, bob, { period: 'monthly' }), 'bad-request');
  });
  test('pages of 50 cover 120 players once, in order', async () => {
    const col = db.collection(`leaderboards/daily_${DAY}/entries`);
    const batch = db.batch();
    for (let i = 0; i < 120; i++) {
      batch.set(col.doc(`u${i}`), {
        displayName: `P ${i}`, avatarId: 'owl', score: 1000 - Math.floor(i / 3), totalTimeMs: 1000 + (i % 3),
        submittedAt: new Date(w.time + i),
      });
    }
    await batch.commit();
    const seen: string[] = [];
    let query = col.orderBy('score', 'desc').orderBy('totalTimeMs').orderBy('submittedAt').limit(50);
    for (;;) {
      const page = await query.get();
      seen.push(...page.docs.map((d) => d.id));
      if (page.size < 50) break;
      query = query.startAfter(page.docs.at(-1)!);
    }
    assert.deepEqual(seen, Array.from({ length: 120 }, (_, i) => `u${i}`));
  });
});

describe('verified friend challenges', () => {
  const nextDay = async () => {
    w.advance(86_400_000);
  };
  test('carries the verified score and never the creator\'s id', async () => {
    const mine = await playDaily(w, ann);
    const c = await createFriendChallenge(w, ann, { dateKey: DAY });
    assert.equal(c.score, mine.score);
    const seen = await getFriendChallenge(w, bob, { code: c.code });
    assert.deepEqual([seen.creatorScore, seen.next, seen.myScore, seen.completions], [mine.score, 'daily', null, null]);
    assert.equal(JSON.stringify(seen).includes('ann'), false);
    assert.equal((await getFriendChallenge(w, ann, { code: c.code })).next, 'own');
  });
  test('needs a finished verified Daily', async () => {
    await rejects(createFriendChallenge(w, ann, { dateKey: DAY }), 'no-verified-result');
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    await playOne(w, ann, attemptId, 0);
    await rejects(createFriendChallenge(w, ann, { dateKey: DAY }), 'no-verified-result');
  });
  test('sharing the same day twice gives the same code', async () => {
    await playDaily(w, ann);
    const [a, b] = [await createFriendChallenge(w, ann, { dateKey: DAY }), await createFriendChallenge(w, ann, { dateKey: DAY })];
    assert.equal(a.code, b.code);
  });
  test('today\'s set can only be played as the own Daily', async () => {
    await playDaily(w, ann);
    const { code } = await createFriendChallenge(w, ann, { dateKey: DAY });
    await rejects(startAttempt(w, bob, { challengeCode: code }), 'play-daily');
    const r = await playDaily(w, bob, { wrong: 1 });
    const seen = await getFriendChallenge(w, bob, { code });
    assert.deepEqual([seen.next, seen.myScore], ['done', r.score]);
  });
  test('an earlier day is played apart from every leaderboard, once', async () => {
    await playDaily(w, ann);
    const { code } = await createFriendChallenge(w, ann, { dateKey: DAY });
    await nextDay();
    assert.equal((await getFriendChallenge(w, bob, { code })).next, 'friend');
    const { attemptId } = await startAttempt(w, bob, { challengeCode: code });
    for (let i = 0; i < 5; i++) await playOne(w, bob, attemptId, i);
    const r = await submitAttempt(w, bob, { attemptId, idempotencyKey: KEY });
    assert.deepEqual([r.kind, r.rank], ['friend', null]);
    await submitAttempt(w, bob, { attemptId, idempotencyKey: KEY });
    assert.equal((await db.collectionGroup('entries').get()).docs.some((d) => d.id === 'bob'), false);
    assert.equal((await getFriendChallenge(w, ann, { code })).completions, 1);
    assert.equal((await startAttempt(w, bob, { challengeCode: code })).status, 'final');
  });
  test('the creator, and anyone who played that Daily, cannot replay the set', async () => {
    await playDaily(w, ann);
    await playDaily(w, bob);
    const { code } = await createFriendChallenge(w, ann, { dateKey: DAY });
    await nextDay();
    await rejects(startAttempt(w, ann, { challengeCode: code }), 'own-challenge');
    await rejects(startAttempt(w, bob, { challengeCode: code }), 'already-played');
  });
  test('expires after 7 days', async () => {
    await playDaily(w, ann);
    const { code } = await createFriendChallenge(w, ann, { dateKey: DAY });
    w.advance(7 * 86_400_000);
    assert.deepEqual([(await getFriendChallenge(w, bob, { code })).next], ['expired']);
    await rejects(startAttempt(w, bob, { challengeCode: code }), 'challenge-expired');
  });
  test('unknown and offline codes are refused; guessing is rate limited', async () => {
    await rejects(getFriendChallenge(w, bob, { code: '7K4QX9MD' }), 'bad-request'); // offline format
    await rejects(startAttempt(w, bob, { challengeCode: 'ZZZZZZZZ' }), 'challenge-not-found');
    for (let i = 0; i < 30; i++) await rejects(getFriendChallenge(w, bob, { code: 'ZZZZZZZZ' }), 'challenge-not-found');
    await rejects(getFriendChallenge(w, bob, { code: 'ZZZZZZZZ' }), 'rate-limited');
  });
  test('at most 20 creations per day', async () => {
    await playDaily(w, ann);
    for (let i = 0; i < 20; i++) await createFriendChallenge(w, ann, { dateKey: DAY });
    await rejects(createFriendChallenge(w, ann, { dateKey: DAY }), 'rate-limited');
  });
});

describe('profile', () => {
  test('the first call creates a profile without personal data', async () => {
    await startAttempt(w, ann, { dateKey: DAY });
    const u = (await db.doc('users/ann').get()).data()!;
    assert.deepEqual(Object.keys(u).sort(), ['avatarId', 'createdAt', 'displayName', 'providers', 'settings', 'status']);
    assert.deepEqual([u.status, u.providers], ['active', ['anonymous']]);
    assert.match(u.displayName, /^[A-Z][a-z]+ [A-Z][a-z]+ \d{1,2}$/);
  });
  test('linking Google keeps the profile and only changes the provider', async () => {
    await playDaily(w, ann);
    const before = (await db.doc('users/ann').get()).data()!;
    await getMyRank(w, google('ann'), { period: 'daily' });
    assert.deepEqual((await db.doc('users/ann').get()).data(), { ...before, providers: ['google'] });
  });
  test('a new name appears on the running boards; bad names are refused', async () => {
    await playDaily(w, ann);
    await updateProfile(w, ann, { displayName: ' Big  Owl ', avatarId: 'fox' });
    for (const b of [`daily_${DAY}`, 'weekly_2027-W10']) {
      const e = (await db.doc(`leaderboards/${b}/entries/ann`).get()).data()!;
      assert.deepEqual([e.displayName, e.avatarId], ['Big Owl', 'fox']);
    }
    await rejects(updateProfile(w, ann, { displayName: 'ab' }), 'name-length');
    await rejects(updateProfile(w, ann, { displayName: 'fuck you' }), 'name-blocked');
    await rejects(updateProfile(w, ann, { avatarId: 'http://x' }), 'bad-avatar');
    await rejects(updateProfile(w, ann, { status: 'active' }), 'bad-request');
  });
  test('a banned player is stopped, also in the middle of a game', async () => {
    const { attemptId } = await startAttempt(w, ann, { dateKey: DAY });
    for (let i = 0; i < 5; i++) await playOne(w, ann, attemptId, i);
    await db.doc('users/ann').update({ status: 'banned' });
    await rejects(submitAttempt(w, ann, { attemptId, idempotencyKey: KEY }), 'banned');
    await rejects(startAttempt(w, ann, { dateKey: DAY }), 'banned');
    assert.equal((await db.collectionGroup('entries').get()).size, 0);
  });
});

describe('progress sync', () => {
  const me = google('ann');
  const day = (dateKey: string, score: number, extra = {}) => ({ dateKey, score, correct: 3, completedAt: 1_800_000_000_000, ...extra });
  test('two phones merge without losing or replacing anything, in any order', async () => {
    const phoneA = { days: [day('2027-02-27', 500), day('2027-03-01', 600)], achievements: { first_daily: 2000 } };
    const phoneB = { days: [day('2027-03-01', 999), day('2027-03-02', 700)], achievements: { first_daily: 1000, streak_3: 3000 } };
    await syncProgress(w, me, phoneA);
    const merged = await syncProgress(w, me, phoneB);
    assert.deepEqual(merged.days.map((d) => [d.dateKey, d.score]), [['2027-02-27', 500], ['2027-03-01', 600], ['2027-03-02', 700]]);
    assert.deepEqual(merged.achievements, { first_daily: 1000, streak_3: 3000 });
    assert.deepEqual(await syncProgress(w, me, phoneA), merged, 'a late repeat changes nothing');
    assert.deepEqual(await syncProgress(w, me, {}), merged, 'a new phone gets everything');
  });
  test('a claimed verified day is checked against the server\'s attempt', async () => {
    const real = await playDaily(w, me, { wrong: 1 });
    const merged = await syncProgress(w, me, { days: [day(DAY, 1000, { verified: true }), day('2027-03-09', 1000, { verified: true })] });
    assert.deepEqual(merged.days.map((d) => [d.dateKey, d.score, d.verified]), [['2027-03-09', 1000, false], [DAY, real.score, true]]);
  });
  test('a verified result replaces an offline one for the same day, never the other way', async () => {
    await syncProgress(w, me, { days: [day(DAY, 100)] });
    const real = await playDaily(w, me);
    await syncProgress(w, me, { days: [day(DAY, real.score!, { verified: true })] });
    const merged = await syncProgress(w, me, { days: [day(DAY, 100)] });
    assert.deepEqual([merged.days[0]!.score, merged.days[0]!.verified], [real.score, true]);
  });
  test('synced scores never reach a leaderboard', async () => {
    await syncProgress(w, me, { days: [day(DAY, 1000)] });
    assert.equal((await db.collectionGroup('entries').get()).size, 0);
  });
  test('a phone with a clock ahead syncs its other days; the future day is left out', async () => {
    const merged = await syncProgress(w, me, {
      days: [day(DAY, 500), day('2027-03-20', 900)],
      achievements: { first_daily: 4_000_000_000_000 },
    });
    assert.deepEqual(merged.days.map((d) => d.dateKey), [DAY]);
    assert.ok(merged.days[0]!.completedAt <= w.time && merged.achievements.first_daily! <= w.time);
  });
  test('guests cannot sync and bad data is refused', async () => {
    await rejects(syncProgress(w, ann, { days: [day(DAY, 1)] }), 'guest-account');
    for (const bad of [day(DAY, 1001), day(DAY, -1), day(DAY, 1.5), day('x', 1), null, day(DAY, 1, { correct: 6 })]) {
      await rejects(syncProgress(w, me, { days: [bad] }), 'bad-request');
    }
    await rejects(syncProgress(w, me, { days: Array.from({ length: 401 }, () => day(DAY, 1)) }), 'bad-request');
    await rejects(syncProgress(w, me, { achievements: { 'a.b/c': 1 } }), 'bad-request');
  });
});

describe('account deletion', () => {
  test('removes every document of the player and nothing of others', async () => {
    const me = google('ann');
    await playDaily(w, me);
    await playDaily(w, bob);
    const { code } = await createFriendChallenge(w, me, { dateKey: DAY });
    await syncProgress(w, me, { days: [{ dateKey: DAY, score: 1, correct: 1, completedAt: 1 }], achievements: { first_daily: 1 } });
    await rejects(deleteAccount(w, me, {}), 'not-confirmed');
    assert.deepEqual(await deleteAccount(w, me, { confirm: true }), { deleted: true });

    const left: string[] = [];
    for (const c of await db.listCollections()) {
      for (const d of (await db.collectionGroup(c.id).get()).docs) if (JSON.stringify([d.ref.path, d.data()]).includes('ann')) left.push(d.ref.path);
    }
    for (const g of ['entries', 'progress']) {
      for (const d of (await db.collectionGroup(g).get()).docs) if (JSON.stringify([d.ref.path, d.data()]).includes('ann')) left.push(d.ref.path);
    }
    assert.deepEqual(left, []);
    assert.ok(w.deleted.has('ann'));
    assert.equal((await db.doc(`friendChallenges/${code}`).get()).exists, false);
    assert.equal((await db.collectionGroup('entries').get()).size, 2, 'bob keeps both entries');
    assert.ok((await db.doc('users/bob').get()).exists);
  });
  test('a delete that fails is reported, and the retry removes the leaderboard rows', async () => {
    await playDaily(w, ann);
    const real = w.db.bulkWriter;
    w.db.bulkWriter = () => {
      const writer = real.call(w.db);
      writer.delete = () => Promise.reject(new Error('unavailable'));
      return writer;
    };
    try {
      await assert.rejects(deleteAccount(w, ann, { confirm: true }), /unavailable/);
    } finally {
      w.db.bulkWriter = real;
    }
    await deleteAccount(w, ann, { confirm: true });
    assert.equal((await db.collectionGroup('entries').get()).size, 0);
  });
  test('an old token cannot bring the account back; repeating is safe', async () => {
    await playDaily(w, ann);
    await deleteAccount(w, ann, { confirm: true });
    await rejects(startAttempt(w, ann, { dateKey: DAY }), 'account-deleted');
    assert.deepEqual(await deleteAccount(w, ann, { confirm: true }), { deleted: true });
    assert.equal((await db.doc('users/ann').get()).exists, false);
  });
  test('an interrupted deletion blocks play and can be finished', async () => {
    await playDaily(w, ann);
    await db.doc('users/ann').update({ status: 'deleting' });
    await rejects(startAttempt(w, ann, { dateKey: DAY }), 'account-deleting');
    await deleteAccount(w, ann, { confirm: true });
    assert.equal((await db.collection('challengeAttempts').get()).size, 0);
  });
});
