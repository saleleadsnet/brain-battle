// Deployed functions must refuse calls without App Check. The emulators have
// no App Check, so this serves the real exported functions over HTTP with the
// production setting (FUNCTIONS_EMULATOR unset).
import assert from 'node:assert/strict';
import { createServer } from 'node:http';
import type { AddressInfo } from 'node:net';
import { test } from 'node:test';
import express from 'express';

test('every callable refuses a request without an App Check token', async () => {
  delete process.env.FUNCTIONS_EMULATOR;
  process.env.GCLOUD_PROJECT = 'demo-app-check';
  const exported = (await import('../../src/index.ts')) as Record<string, any>;
  const callables = Object.keys(exported).filter((k) => exported[k].__endpoint?.callableTrigger);
  assert.equal(callables.length, 10);
  const server = express();
  server.use(express.json());
  for (const name of callables) server.post(`/${name}`, (req, res) => exported[name](req, res));
  const listener = createServer(server).listen(0, '127.0.0.1');
  await new Promise((r) => listener.once('listening', r));
  const { port } = listener.address() as AddressInfo;
  try {
    for (const name of callables) {
      const r = await fetch(`http://127.0.0.1:${port}/${name}`, {
        method: 'POST', headers: { 'content-type': 'application/json' }, body: '{"data":{}}',
      });
      const { error } = (await r.json()) as any;
      assert.deepEqual([r.status, error.status], [401, 'UNAUTHENTICATED'], name);
      // Our own signed-out check would add a reason: the call never got there.
      assert.equal(error.details, undefined, name);
      const { maxInstances, availableMemoryMb, timeoutSeconds } = exported[name].__endpoint;
      assert.ok(maxInstances <= 10 && availableMemoryMb === 256 && timeoutSeconds === 30, name);
    }
  } finally {
    listener.close();
  }
});
