import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { describe, test } from 'node:test';
import { randomCode } from '../../src/challenges.ts';
import { CODE_PATTERN } from '../../src/attempts.ts';
import { dateKeyFor, difficultyFor, isoWeekEnd, isoWeekKey, parseDateKey, weekdayOf } from '../../src/domain/days.ts';
import { evaluate, GRACE_MS, parseAnswer } from '../../src/domain/grading.ts';
import { fnv1a32 } from '../../src/domain/hashing.ts';
import { generatedProfile, validateDisplayName } from '../../src/domain/names.ts';
import { displayMs, toPublic } from '../../src/domain/puzzle.ts';
import { integerMedian, scorePuzzle } from '../../src/domain/scoring.ts';
import { checkPool } from '../../src/pool.ts';

const root = new URL('../../../../', import.meta.url);
const json = (path: string) => JSON.parse(readFileSync(new URL(path, root), 'utf8'));
const vectors = (name: string) => json(`shared-test-vectors/${name}`);
const bank = json('app/assets/puzzles/bank_v1.json');
const practice = json('app/assets/puzzles/practice_v1.json');
const testPool = () => json('firebase/functions/testdata/competitive_pool.test.json');
const byId = new Map<string, any>(bank.puzzles.map((p: any) => [p.id, p]));

describe('shared vectors (same files as the Dart app)', () => {
  test('hashing', () => {
    for (const c of vectors('hashing_v1.json').fnv1a32) assert.equal(fnv1a32(c.input), c.hash);
  });
  test('scoring', () => {
    const { cases } = vectors('scoring_v1.json');
    assert.ok(cases.length > 10);
    for (const c of cases) assert.deepEqual(scorePuzzle(c), { base: c.base, speed: c.speed });
  });
  test('grading of real puzzles', () => {
    const { cases } = vectors('grading_v1.json');
    assert.ok(cases.length > 60);
    for (const c of cases) {
      const p = byId.get(c.puzzleId);
      const answer = parseAnswer(p, c.answer);
      assert.ok(answer, `${c.puzzleId} answer must parse`);
      const elapsed = p.answerFormat === 'reaction' ? 60_000 : c.answerTimeMs + displayMs(p);
      const { outcome, flags } = evaluate(p, p.accepted, { answer, clientMs: c.answerTimeMs, serverElapsedMs: elapsed });
      const { cNum, cDen, timeMs, base, speed } = outcome;
      assert.deepEqual({ cNum, cDen, timeMs, base, speed }, c.expected, c.puzzleId);
      assert.deepEqual(flags, []);
    }
  });
  test('weekdays and ISO weeks across year changes', () => {
    for (const c of vectors('days_v1.json').cases) {
      assert.equal(weekdayOf(c.dateKey), c.weekday);
      assert.equal(isoWeekKey(c.dateKey), c.isoWeek);
    }
  });
});

describe('UTC days', () => {
  test('the day changes exactly at 00:00 UTC', () => {
    assert.equal(dateKeyFor(new Date('2027-03-14T23:59:59.999Z')), '2027-03-14');
    assert.equal(dateKeyFor(new Date('2027-03-15T00:00:00.000Z')), '2027-03-15');
  });
  test('rejects dates that do not exist', () => {
    for (const bad of ['2027-02-29', '2027-13-01', '2027-1-1', '', null, 5, '2027-01-01T00:00:00Z']) {
      assert.equal(parseDateKey(bad), null);
    }
    assert.ok(parseDateKey('2028-02-29'));
  });
  test('week end and difficulty', () => {
    assert.equal(isoWeekEnd('2027-01-01').toISOString(), '2027-01-04T00:00:00.000Z');
    assert.equal(isoWeekEnd('2027-01-04').toISOString(), '2027-01-11T00:00:00.000Z');
    assert.deepEqual(difficultyFor('2027-01-04').preferred, 1);
    assert.deepEqual(difficultyFor('2027-01-06').preferred, 2);
    assert.deepEqual(difficultyFor('2027-01-08').preferred, 3);
  });
});

describe('timing rules', () => {
  const num = byId.get('num-000001'); // 45 s limit, 10 s par, answer 45
  const right = { kind: 'choice', option: '45' } as const;
  const run = (clientMs: number, serverElapsedMs: number, p = num, answer: any = right) =>
    evaluate(p, p.accepted, { answer, clientMs, serverElapsedMs });

  test('a claimed 1 ms is raised to what the server saw', () => {
    const { outcome, flags } = run(1, 30_000);
    assert.equal(outcome.timeMs, 30_000 - GRACE_MS);
    assert.equal(outcome.speed, Math.floor((100 * 18_000) / 35_000));
    assert.deepEqual(flags, ['timing_raised']);
  });
  test('an honest time within the grace is kept', () => {
    assert.deepEqual(run(12_000, 14_500), { outcome: run(12_000, 12_000).outcome, flags: [] });
  });
  test('a time longer than the server saw is clamped', () => {
    const { outcome, flags } = run(40_000, 5_000);
    assert.equal(outcome.timeMs, 8_000);
    assert.deepEqual(flags, ['timing_clamped']);
  });
  test('an answer after the limit and grace scores zero, however it is labelled', () => {
    const { outcome, flags } = run(5_000, 45_000 + GRACE_MS);
    assert.deepEqual([outcome.timedOut, outcome.base, outcome.speed], [true, 0, 0]);
    assert.ok(flags.includes('late'));
    assert.equal(run(44_000, 45_000 + GRACE_MS - 1).outcome.base, 100);
  });
  test('the Memory display time is not charged', () => {
    const mem = byId.get('mem-000001'); // shown for 3 s, par 8 s
    const { outcome, flags } = run(8_000, 8_000 + 3_000 + GRACE_MS, mem, { kind: 'multi', cells: [1, 2, 8] });
    assert.deepEqual([outcome.base, outcome.speed, flags], [100, 100, []]);
  });
  test('no answer scores zero', () => {
    const { outcome } = run(45_000, 45_100, num, null);
    assert.deepEqual([outcome.timedOut, outcome.cNum, outcome.cDen, outcome.base], [true, 0, 1, 0]);
  });
  test('reaction trials faster than they can be played are rejected', () => {
    const rea = byId.get('rea-000001');
    const answer = { kind: 'reaction', trialsMs: [100, 100, 100, 100, 100] } as const;
    const fake = run(0, 2_000, rea, answer);
    assert.deepEqual([fake.outcome.base, fake.outcome.speed, fake.flags], [0, 0, ['impossible_reaction']]);
    assert.equal(run(0, 20_000, rea, answer).outcome.base, 100);
  });
  test('reactions under 100 ms never count', () => {
    const rea = byId.get('rea-000001');
    const { outcome } = run(0, 60_000, rea, { kind: 'reaction', trialsMs: [1, 1, 50, 99, 99] });
    assert.deepEqual([outcome.cNum, outcome.base, outcome.speed], [0, 0, 0]);
  });
});

describe('answers are parsed strictly', () => {
  const cases: [string, string, unknown[]][] = [
    ['mcq', 'num-000001', [{ kind: 'choice', option: 'nope' }, { kind: 'tap', cell: 1 }, { kind: 'choice' }, 'x', [], 1]],
    ['tap', 'odd-000001', [{ kind: 'tap', cell: 9 }, { kind: 'tap', cell: -1 }, { kind: 'tap', cell: 1.5 }, { kind: 'tap', cell: '1' }]],
    ['multi', 'mem-000001', [
      { kind: 'multi', cells: [1, 1, 2] },
      { kind: 'multi', cells: [0, 1, 2, 3] },
      { kind: 'multi', cells: [99] },
      { kind: 'multi', cells: 'all' },
    ]],
    ['reaction', 'rea-000001', [
      { kind: 'reaction', trialsMs: [200] },
      { kind: 'reaction', trialsMs: [200, 200, 200, 200, 200, 200] },
      { kind: 'reaction', trialsMs: [-5, 200, 200, 200, 200] },
      { kind: 'reaction', trialsMs: ['200', 200, 200, 200, 200] },
    ]],
  ];
  for (const [name, id, bad] of cases) {
    test(name, () => {
      for (const b of bad) assert.equal(parseAnswer(byId.get(id), b), null, JSON.stringify(b));
    });
  }
});

test('integerMedian', () => {
  assert.equal(integerMedian([]), null);
  assert.equal(integerMedian([5, 1, 3]), 3);
  assert.equal(integerMedian([1, 2, 4, 9]), 3);
});

test('a public puzzle never carries the answer or explanation', () => {
  for (const p of testPool().puzzles) {
    const pub: any = toPublic(p);
    assert.equal('accepted' in pub || 'explanation' in pub, false);
  }
});

describe('pool import checks', () => {
  test('the test pool is valid and shares nothing with the public banks', () => {
    assert.deepEqual(checkPool(testPool(), [bank, practice]), []);
  });
  test('every bundled puzzle passes the structural rules but is refused as competitive content', () => {
    const copy = bank.puzzles.map((p: any) => ({ ...p, pool: 'competitive' }));
    const issues = checkPool({ bankVersion: 'x', puzzles: copy }, [bank]);
    assert.equal(issues.length, bank.puzzles.length);
    assert.ok(issues.every((i) => i.includes('same content as')));
  });
  test('finds broken records', () => {
    const broken: [string, (p: any) => void][] = [
      ['accepted option', (p) => (p.accepted = ['?'])],
      ['two answers', (p) => (p.accepted = p.options.slice(0, 2))],
      ['unreviewed', (p) => (p.status = 'draft')],
      ['wrong pool', (p) => (p.pool = 'daily')],
      ['par above limit', (p) => (p.parMs = p.timeLimitMs)],
      ['no content', (p) => delete p.content],
    ];
    for (const [name, change] of broken) {
      const pool = testPool();
      change(pool.puzzles.find((p: any) => p.answerFormat === 'mcq'));
      assert.ok(checkPool(pool, []).length > 0, name);
    }
    const odd = testPool();
    odd.puzzles.find((p: any) => p.category === 'odd_one_out').accepted = ['8'];
    assert.equal(checkPool(odd, []).length, 1);
  });
});

describe('names', () => {
  test('generated names are valid, stable and never blocked', () => {
    for (let i = 0; i < 3000; i++) {
      const p = generatedProfile(`user-${i}`);
      assert.deepEqual(validateDisplayName(p.displayName), { name: p.displayName });
    }
    assert.deepEqual(generatedProfile('a'), generatedProfile('a'));
  });
  test('accepts normal names in several scripts', () => {
    for (const n of ['Faisal Khan', 'علی رضا', 'Zoë-99', 'J.R. Smith', 'Cassandra', 'Scunthorpe99', 'Ali 455']) {
      assert.ok('name' in validateDisplayName(n), n);
    }
    assert.deepEqual(validateDisplayName('  Big   Owl  '), { name: 'Big Owl' });
  });
  test('rejects bad length, characters and abuse', () => {
    const error = (n: unknown) => (validateDisplayName(n) as any).error;
    assert.equal(error('ab'), 'length');
    assert.equal(error('a'.repeat(21)), 'length');
    for (const n of ['<script>', 'a@b.com', 'www/x', '...', 'a\u202Ebc', 'hi\u200Bthere', null, 7]) assert.equal(error(n), 'characters', String(n));
    for (const n of ['F.u.c.k you', 'sh1t head', 'fuuuck', 'Admin', 'the official', 'Fück']) assert.equal(error(n), 'blocked', n);
  });
});

test('server challenge codes can never be offline codes', () => {
  const alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';
  for (let i = 0; i < 2000; i++) {
    const code = randomCode();
    assert.match(code, CODE_PATTERN);
    // The format version is the top 4 bits; offline codes use 1 and 2.
    assert.ok(alphabet.indexOf(code[0]!) >> 1 >= 8);
  }
});
