import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
// @ts-expect-error plain JavaScript, so that it runs before anything is installed
import { configFrom, functionNames, isDevProject, missingIndexes, ttlGroups, ttlStates } from '../../../dev.mjs';

const services = (o: { project?: string; pkg?: string; oauth?: number[] } = {}) => ({
  project_info: { project_id: o.project ?? 'game-dev-1', project_number: '42' },
  client: [
    { client_info: { mobilesdk_app_id: 'other', android_client_info: { package_name: 'com.other' } }, api_key: [{ current_key: 'no' }] },
    {
      client_info: {
        mobilesdk_app_id: '1:42:android:ab',
        android_client_info: { package_name: o.pkg ?? 'com.inodes.brainbattle.dev' },
      },
      oauth_client: (o.oauth ?? [1, 3]).map((t) => ({ client_id: `client${t}`, client_type: t })),
      api_key: [{ current_key: 'key' }],
    },
  ],
});

test('config/dev.json gets every setting the app asks for', () => {
  const config = configFrom(services());
  const example = JSON.parse(readFileSync(new URL('../../../../config/example.json', import.meta.url), 'utf8'));
  assert.deepEqual(Object.keys(config), Object.keys(example));
  assert.equal(config.GOOGLE_SERVER_CLIENT_ID, 'client3', 'the web client, not the Android one');
  assert.equal(config.FIREBASE_APP_ID, '1:42:android:ab');
});

test('a wrong or unfinished project is refused with the next step', () => {
  assert.throws(() => configFrom(services({ project: 'game-1' })), /not a development project/);
  assert.throws(() => configFrom(services({ pkg: 'com.inodes.brainbattle' })), /no Android app/);
  assert.throws(() => configFrom(services({ oauth: [1] })), /Google sign-in/);
  assert.throws(() => configFrom(services({ oauth: [3] })), /SHA-1/);
  assert.equal(isDevProject('devious-game'), false);
  assert.equal(isDevProject('game-dev & calc'), false);
});

test('verify compares with this repository', () => {
  const spec = JSON.parse(readFileSync(new URL('../../../firestore.indexes.json', import.meta.url), 'utf8'));
  // Firestore reports the implied __name__ field too.
  const live = structuredClone(spec);
  for (const i of live.indexes) i.fields.push({ fieldPath: '__name__', order: 'ASCENDING' });
  assert.deepEqual(missingIndexes(spec, live), []);
  live.indexes.pop();
  assert.equal(missingIndexes(spec, live).length, 1);
  assert.deepEqual(ttlGroups(spec), ['challengeAttempts', 'entries', 'friendChallenges', 'rateLimits']);
  const name = 'projects/p/databases/(default)/collectionGroups/entries/fields/expireAt';
  assert.deepEqual(ttlStates([{ name, ttlConfig: { state: 'ACTIVE' } }]), { entries: 'ACTIVE' });
  assert.equal(functionNames(readFileSync(new URL('../../src/index.ts', import.meta.url), 'utf8')).length, 11);
});
