// The deployed code path: real client SDK -> Auth emulator token -> Functions
// emulator -> Firestore emulator (rules included). App Check is not part of
// the emulators, so its enforcement is NOT covered here.
import assert from 'node:assert/strict';
import { after, before, test } from 'node:test';
import { deleteApp, initializeApp } from 'firebase/app';
import {
  connectAuthEmulator, getAuth, GoogleAuthProvider, linkWithCredential, signInAnonymously, signInWithCredential, signOut,
} from 'firebase/auth';
import { collection, connectFirestoreEmulator, doc, getDoc, getDocs, getFirestore, limit, orderBy, query, setLogLevel, updateDoc } from 'firebase/firestore';
import { connectFunctionsEmulator, getFunctions, httpsCallable } from 'firebase/functions';
import { publishDailyChallenges } from '../../src/publish.ts';
import { answerFor, close, db, rejects, World } from '../emulator/helpers.ts';

setLogLevel('silent');
const app = initializeApp({ projectId: 'demo-brain-battle', apiKey: 'emulator' });
const auth = getAuth(app);
connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true });
const store = getFirestore(app);
connectFirestoreEmulator(store, '127.0.0.1', 8080);
const functions = getFunctions(app, 'us-central1');
connectFunctionsEmulator(functions, '127.0.0.1', 5001);
const call = async (name: string, data: unknown): Promise<any> => (await httpsCallable(functions, name)(data)).data;
const today = () => new Date().toISOString().slice(0, 10);

before(async () => {
  const w = new World(new Date().toISOString());
  await w.seed();
  await publishDailyChallenges(w);
});
after(async () => {
  await deleteApp(app);
  await close();
});

test('signed-out calls are refused by every function', async () => {
  for (const name of ['startAttempt', 'markPuzzleStart', 'submitAnswer', 'submitAttempt', 'createFriendChallenge',
    'getFriendChallenge', 'getMyRank', 'updateProfile', 'syncProgress', 'deleteAccount']) {
    await rejects(call(name, {}), 'signed-out');
  }
});

test('guest plays, links Google keeping the uid, syncs, and deletes the account', async () => {
  const { user } = await signInAnonymously(auth);
  const guestUid = user.uid;
  const start = await call('startAttempt', { dateKey: today() });
  const { attemptId } = start;
  for (let index = 0; index < 5; index++) {
    const { puzzle } = await call('markPuzzleStart', { attemptId, index });
    assert.equal('accepted' in puzzle, false);
    // Reactions cannot be played faster than their delays; send a miss.
    const answer = answerFor(puzzle, puzzle.answerFormat !== 'reaction');
    if (puzzle.answerFormat === 'reaction') await new Promise((r) => setTimeout(r, 2600));
    const { outcome } = await call('submitAnswer', { attemptId, index, answer, clientMs: 1500 });
    assert.equal(outcome.base, puzzle.answerFormat === 'reaction' ? 0 : 100);
  }
  const key = 'e2e-idempotency-key-1';
  const result = await call('submitAttempt', { attemptId, idempotencyKey: key });
  assert.deepEqual([result.score, result.rank], [800, 1]);
  assert.equal((await call('submitAttempt', { attemptId, idempotencyKey: key })).score, 800);

  // What the app reads directly, through the security rules.
  const board = query(
    collection(store, `leaderboards/daily_${today()}/entries`),
    orderBy('score', 'desc'), orderBy('totalTimeMs'), orderBy('submittedAt'), limit(50),
  );
  assert.deepEqual((await getDocs(board)).docs.map((d) => [d.id, d.get('score')]), [[guestUid, 800]]);
  await assert.rejects(updateDoc(doc(store, `leaderboards/daily_${today()}/entries/${guestUid}`), { score: 1000 }));
  await rejects(call('syncProgress', {}), 'guest-account');

  const google = GoogleAuthProvider.credential('{"sub": "g-1", "email": "player@example.com", "email_verified": true}');
  await linkWithCredential(user, google);
  assert.equal(auth.currentUser!.uid, guestUid);
  await user.getIdToken(true);
  const synced = await call('syncProgress', { days: [{ dateKey: today(), score: 1000, correct: 5, completedAt: Date.now(), verified: true }] });
  assert.deepEqual(synced.days.map((d: any) => [d.score, d.verified]), [[800, true]]);
  const profile = await getDoc(doc(store, `users/${guestUid}`));
  assert.deepEqual(profile.get('providers'), ['google']);
  assert.equal(JSON.stringify(profile.data()).includes('example.com'), false, 'no email is stored');

  // Another phone: signing in finds the same account.
  await signOut(auth);
  const again = await signInWithCredential(auth, google);
  assert.equal(again.user.uid, guestUid);
  assert.equal((await call('syncProgress', {})).days.length, 1);

  assert.deepEqual(await call('deleteAccount', { confirm: true }), { deleted: true });
  await rejects(call('startAttempt', { dateKey: today() }), 'account-deleted');
  assert.equal((await db.collectionGroup('entries').get()).size, 0);
  await signOut(auth);
  const fresh = await signInWithCredential(auth, google);
  assert.notEqual(fresh.user.uid, guestUid, 'the old sign-in is gone');
});
