// What `firebase deploy --only firestore` sends to Google for our indexes and
// TTL policies: the installed CLI's own deploy code against a local server.
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { createRequire } from 'node:module';
import { test } from 'node:test';

const require = createRequire(import.meta.url);

test('the CLI creates every index and all four TTL policies', async () => {
  const spec = JSON.parse(readFileSync(new URL('../../../firestore.indexes.json', import.meta.url), 'utf8'));
  const sent: { method: string; url: string; body: any }[] = [];
  const server = createServer((req, res) => {
    let raw = '';
    req.on('data', (d) => (raw += d));
    req.on('end', () => {
      if (req.method !== 'GET') sent.push({ method: req.method!, url: req.url!, body: JSON.parse(raw) });
      res.setHeader('content-type', 'application/json').end('{}');
    });
  }).listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  process.env.FIRESTORE_URL = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  require('firebase-tools/lib/apiv2').setAccessToken('test');
  try {
    const { FirestoreApi } = require('firebase-tools/lib/firestore/api');
    await new FirestoreApi().deploy({ project: 'demo-x', nonInteractive: true }, spec.indexes, spec.fieldOverrides);
  } finally {
    server.close();
    delete process.env.FIRESTORE_URL;
  }
  assert.equal(sent.filter((r) => r.method === 'POST' && r.url.endsWith('/indexes')).length, spec.indexes.length);
  const ttl = sent.filter((r) => r.method === 'PATCH');
  assert.deepEqual(
    ttl.map((r) => /collectionGroups\/(\w+)\/fields\/(\w+)$/.exec(r.url)!.slice(1).join('.')).sort(),
    ['challengeAttempts.expireAt', 'entries.expireAt', 'friendChallenges.expireAt', 'rateLimits.expireAt'],
  );
  for (const r of ttl) assert.deepEqual(r.body, { indexConfig: { indexes: [] }, ttlConfig: {} });
});
