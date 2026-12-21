// Security rules with real client SDKs against the Firestore emulator.
import { readFileSync } from 'node:fs';
import { after, before, describe, test } from 'node:test';
import type { RulesTestEnvironment } from '@firebase/rules-unit-testing';
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing';
import {
  collection, collectionGroup, deleteDoc, doc, getDoc, getDocs, limit, orderBy, query, setDoc, setLogLevel, updateDoc, where,
} from 'firebase/firestore';

setLogLevel('silent'); // Expected denials would flood the log.
let env: RulesTestEnvironment;
const as = (uid: string) => env.authenticatedContext(uid).firestore();
const anon = () => env.unauthenticatedContext().firestore();

/** Every collection with one document, two of them owned by ann. */
const DOCS: Record<string, Record<string, unknown>> = {
  'users/ann': { displayName: 'Ann', avatarId: 'owl', status: 'active', providers: ['google'], settings: { sound: true } },
  'users/ban': { displayName: 'Ban', avatarId: 'owl', status: 'banned', providers: ['google'], settings: {} },
  'users/ann/progress/2027-03': { days: {} },
  'challengeAttempts/ann_2027-03-10': { uid: 'ann', status: 'started', submittedAt: null },
  'leaderboards/daily_2027-03-10/entries/ann': { displayName: 'Ann', avatarId: 'owl', score: 900, totalTimeMs: 1, submittedAt: 1 },
  'friendChallenges/ZZZZZZZZ': { creatorUid: 'ann', creatorScore: 900 },
  'dailyChallenges/2027-03-10': { puzzleIds: [], content: [] },
  'competitivePuzzles/tstnum-000001': { prompt: 'x' },
  'puzzleAnswers/tstnum-000001': { accepted: ['1'] },
  'rateLimits/ann': {},
};

before(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-rules',
    firestore: { rules: readFileSync(new URL('../../../firestore.rules', import.meta.url), 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (c) => {
    for (const [path, data] of Object.entries(DOCS)) await setDoc(doc(c.firestore(), path), data);
  });
});
after(() => env.cleanup());

test('signed-out users can read and write nothing', async () => {
  for (const path of Object.keys(DOCS)) {
    await assertFails(getDoc(doc(anon(), path)));
    await assertFails(setDoc(doc(anon(), path), { a: 1 }));
  }
});

test('no client can create, replace or delete any document', async () => {
  for (const path of Object.keys(DOCS)) {
    await assertFails(setDoc(doc(as('ann'), path), { score: 1000 }));
    await assertFails(deleteDoc(doc(as('ann'), path)));
  }
  for (const path of ['users/bob', 'users/bob/progress/2027-03', 'challengeAttempts/bob_2027-03-10',
    'leaderboards/daily_2027-03-10/entries/bob', 'friendChallenges/YYYYYYYY', 'anything/x']) {
    await assertFails(setDoc(doc(as('bob'), path), { uid: 'bob', score: 1000 }));
  }
});

test('scores and attempts cannot be edited by their owner', async () => {
  await assertFails(updateDoc(doc(as('ann'), 'leaderboards/daily_2027-03-10/entries/ann'), { score: 1000 }));
  await assertFails(updateDoc(doc(as('ann'), 'challengeAttempts/ann_2027-03-10'), { status: 'final', score: 1000 }));
  await assertFails(updateDoc(doc(as('ann'), 'users/ann/progress/2027-03'), { days: { x: 1 } }));
});

test('server-only collections are closed to everyone', async () => {
  for (const c of ['friendChallenges', 'dailyChallenges', 'competitivePuzzles', 'puzzleAnswers', 'rateLimits']) {
    const path = Object.keys(DOCS).find((p) => p.startsWith(`${c}/`))!;
    await assertFails(getDoc(doc(as('ann'), path)));
    await assertFails(getDocs(query(collection(as('ann'), c), limit(1))));
  }
});

describe('users', () => {
  test('only the owner reads the profile and history; nobody lists users', async () => {
    await assertSucceeds(getDoc(doc(as('ann'), 'users/ann')));
    await assertSucceeds(getDocs(collection(as('ann'), 'users/ann/progress')));
    await assertFails(getDoc(doc(as('bob'), 'users/ann')));
    await assertFails(getDocs(collection(as('bob'), 'users/ann/progress')));
    await assertFails(getDocs(query(collection(as('ann'), 'users'), limit(1))));
  });
  test('the owner may change settings only, with known boolean keys', async () => {
    const mine = doc(as('ann'), 'users/ann');
    await assertSucceeds(updateDoc(mine, { settings: { sound: false, haptics: true, reducedMotion: true } }));
    await assertFails(updateDoc(mine, { settings: { sound: 'loud' } }));
    await assertFails(updateDoc(mine, { settings: { theme: true } }));
    await assertFails(updateDoc(mine, { settings: 'x' }));
    for (const change of [{ displayName: 'X' }, { status: 'active', avatarId: 'fox' }, { providers: [] }, { admin: true }]) {
      await assertFails(updateDoc(mine, change));
    }
    await assertFails(updateDoc(doc(as('bob'), 'users/ann'), { settings: {} }));
    await assertFails(updateDoc(doc(as('ban'), 'users/ban'), { settings: { sound: true } }));
  });
});

describe('attempts', () => {
  test('only the owner can get or list them', async () => {
    await assertSucceeds(getDoc(doc(as('ann'), 'challengeAttempts/ann_2027-03-10')));
    await assertFails(getDoc(doc(as('bob'), 'challengeAttempts/ann_2027-03-10')));
    await assertFails(getDoc(doc(as('bob'), 'challengeAttempts/ann_2027-03-11')));
    const list = (uid: string, of: string, n: number) =>
      getDocs(query(collection(as(uid), 'challengeAttempts'), where('uid', '==', of), limit(n)));
    await assertSucceeds(list('ann', 'ann', 50));
    await assertFails(list('ann', 'ann', 51));
    await assertFails(list('bob', 'ann', 10));
  });
});

describe('leaderboards', () => {
  const board = (uid: string) => collection(as(uid), 'leaderboards/daily_2027-03-10/entries');
  test('signed-in players read pages of at most 50', async () => {
    const order = [orderBy('score', 'desc'), orderBy('totalTimeMs'), orderBy('submittedAt')];
    await assertSucceeds(getDocs(query(board('bob'), ...order, limit(50))));
    await assertFails(getDocs(query(board('bob'), ...order, limit(51))));
    await assertFails(getDocs(board('bob')));
    await assertFails(getDocs(query(collectionGroup(as('bob'), 'entries'), limit(5))));
  });
});
