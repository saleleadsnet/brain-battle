import assert from 'node:assert/strict';
import { mkdtempSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath } from 'node:url';
import { couldBeCommitted, targetProblems } from '../../scripts/import_rules.ts';

const testPool = JSON.parse(readFileSync(new URL('../../testdata/competitive_pool.test.json', import.meta.url), 'utf8'));
const real = structuredClone(testPool);
real.bankVersion = 'c1.0.0';
real.puzzles.forEach((p: any, i: number) => {
  p.id = p.id.replace('tst', '');
  p.prompt = `${p.prompt} (${i})`;
});
const at = (o: object) =>
  targetProblems({
    pool: real, testPool, project: 'brain-battle-x', emulator: false,
    couldBeCommitted: false, write: true, confirmed: undefined, ...o,
  });

test('test puzzles never reach production, however they are labelled', () => {
  const confirmed = 'brain-battle-x';
  assert.match(at({ pool: testPool, confirmed })[0]!, /public/);
  const renamed = structuredClone(testPool);
  renamed.bankVersion = 'c1';
  for (const p of renamed.puzzles) p.id = p.id.replace('tst', '');
  assert.match(at({ pool: renamed, confirmed })[0]!, /public/);
  const oneLeft = { ...real, puzzles: [...real.puzzles, renamed.puzzles[0]] };
  assert.match(at({ pool: oneLeft, confirmed })[0]!, /public/);
  assert.deepEqual(at({ pool: testPool, project: 'brain-battle-dev-1' }), []);
  assert.equal(at({ pool: testPool, project: 'devious-game', confirmed: 'devious-game' }).length, 1, '"dev" must be a whole part');
});

test('production needs its id typed twice', () => {
  assert.match(at({})[0]!, /--production brain-battle-x/);
  assert.equal(at({ confirmed: 'other' }).length, 1);
  assert.deepEqual(at({ confirmed: 'brain-battle-x' }), []);
  assert.deepEqual(at({ write: false }), [], 'a check alone writes nothing');
});

test('real puzzles must sit where Git ignores them', () => {
  assert.match(at({ couldBeCommitted: true, project: 'x-dev' })[0]!, /private/);
  const root = fileURLToPath(new URL('../..', import.meta.url));
  assert.equal(couldBeCommitted(join(root, 'private/pool.json')), false);
  assert.equal(couldBeCommitted(join(root, 'testdata/new.json')), true);
  assert.equal(couldBeCommitted(join(root, 'testdata/competitive_pool.test.json')), true);
  const outside = mkdtempSync(join(tmpdir(), 'pool-'));
  assert.equal(couldBeCommitted(join(outside, 'pool.json')), false);
  rmSync(outside, { recursive: true });
});
