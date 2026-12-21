// Independent TypeScript check of the challenge-code vectors (GDD §8.1,
// DECISIONS D-41/D-47). It is a reference for the Phase 3 backend port, not
// app code. Run from the repository root (Node 22.6+):
//   node --experimental-strip-types shared-test-vectors/ts/verify_challenge_codes.ts
// Exits non-zero on the first mismatch. Uses only Number arithmetic that is
// exact below 2^53 (the payload is 40 bits) and Math.imul for 32-bit hashing.
import { readFileSync } from 'node:fs';

const CROCKFORD = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

function fnv1a32(s: string): number {
  let h = 0x811c9dc5;
  for (const b of new TextEncoder().encode(s)) {
    h ^= b;
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return h >>> 0;
}

function mulberry32(seed: number): () => number {
  let state = seed >>> 0;
  return () => {
    state = (state + 0x6d2b79f5) >>> 0;
    let t = state;
    t = Math.imul(t ^ (t >>> 15), t | 1) >>> 0;
    t = ((t + Math.imul(t ^ (t >>> 7), t | 61)) >>> 0) ^ t;
    return (t ^ (t >>> 14)) >>> 0;
  };
}

function crc4(data36: number): number {
  let reg = 0;
  for (let i = 35; i >= 0; i--) {
    const bit = Math.floor(data36 / 2 ** i) % 2;
    const top = (reg >> 3) & 1;
    reg = (reg << 1) & 0xf;
    if ((top ^ bit) === 1) reg ^= 0x3;
  }
  return reg;
}

function gfMul(a: number, b: number): number {
  let r = 0;
  while (b > 0) {
    if (b & 1) r ^= a;
    b >>= 1;
    a <<= 1;
    if (a & 0x20) a ^= 0x25;
  }
  return r;
}

function gfPow(n: number): number {
  let r = 1;
  for (let i = 0; i < n % 31; i++) r = gfMul(r, 2);
  return r;
}

function syndrome(chars: number[]): number {
  return chars.reduce((s, c, i) => s ^ gfMul(gfPow(i + 1), c), 0);
}

function toChars(payload: number): string {
  let out = '';
  for (let i = 7; i >= 0; i--) out += CROCKFORD[Math.floor(payload / 32 ** i) % 32];
  return out;
}

function encode(version: number, major: number, seed: number): string {
  if (version === 1) {
    const data = version * 2 ** 32 + major * 2 ** 22 + seed;
    return toChars(data * 16 + crc4(data));
  }
  const data = version * 2 ** 31 + major * 2 ** 21 + seed;
  const chars = [];
  for (let i = 6; i >= 0; i--) chars.push(Math.floor(data / 32 ** i) % 32);
  return toChars(data * 32 + gfMul(syndrome(chars), gfPow(31 - 8)));
}

type Decoded = { version: number; major: number; seed: number } | string;

function decode(text: string): Decoded {
  let s = text.toUpperCase().replace(/[\s\-_]/g, '');
  if (s === '') return 'empty';
  if (s.length === 10 && s.startsWith('BB')) s = s.slice(2);
  if (s.length !== 8) return 'wrongLength';
  const digits: number[] = [];
  for (let ch of s) {
    ch = ({ I: '1', L: '1', O: '0' } as Record<string, string>)[ch] ?? ch;
    const d = CROCKFORD.indexOf(ch);
    if (d < 0) return 'invalidCharacter';
    digits.push(d);
  }
  const v = digits.reduce((acc, d) => acc * 32 + d, 0);
  const version = Math.floor(v / 2 ** 36);
  if (version === 2) {
    if (syndrome(digits) !== 0) return 'checksum';
    const data = Math.floor(v / 32);
    return { version, major: Math.floor(data / 2 ** 21) % 1024, seed: data % 2 ** 21 };
  }
  if (version === 1) {
    const data = Math.floor(v / 16);
    if (crc4(data) !== v % 16) return 'checksum';
    return { version, major: Math.floor(data / 2 ** 22) % 1024, seed: data % 2 ** 22 };
  }
  return 'unsupportedVersion';
}

function isTypoSafe(code: string): boolean {
  for (let i = 0; i < 8; i++) {
    for (const ch of CROCKFORD) {
      if (ch !== code[i] && typeof decode(code.slice(0, i) + ch + code.slice(i + 1)) !== 'string') {
        return false;
      }
    }
    if (i < 7 && code[i] !== code[i + 1]) {
      const swapped = code.slice(0, i) + code[i + 1] + code[i] + code.slice(i + 2);
      if (typeof decode(swapped) !== 'string') return false;
    }
  }
  return true;
}

type Puzzle = { id: string; category: string; pool: string; status: string; sinceMajor?: number };
const ORDER = ['memory', 'number_logic', 'odd_one_out', 'logic', 'reaction'];

function select(puzzles: Puzzle[], version: number, major: number, seed: number): string[] {
  const rng = mulberry32(fnv1a32(`bb-ch-v${version}|${major}|${seed}`));
  return ORDER.map((cat) => {
    const pool = puzzles
      .filter(
        (p) => p.category === cat && p.pool === 'practice' && p.status === 'approved' &&
          (p.sinceMajor ?? 1) <= major,
      )
      .sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
    return pool[rng() % pool.length].id;
  });
}

let failures = 0;
function check(label: string, actual: unknown, expected: unknown): void {
  if (JSON.stringify(actual) !== JSON.stringify(expected)) {
    failures++;
    console.error(`MISMATCH ${label}: got ${JSON.stringify(actual)}, want ${JSON.stringify(expected)}`);
  }
}

const practice = JSON.parse(readFileSync('app/assets/puzzles/practice_v1.json', 'utf8'));
let checked = 0;
for (const file of ['challenge_codes_v1.json', 'challenge_codes_v2.json']) {
  const v = JSON.parse(readFileSync(`shared-test-vectors/${file}`, 'utf8'));
  check(`${file} bank`, v.practiceBankVersion, practice.bankVersion);
  for (const c of v.codes) {
    check(`${file} encode ${c.code}`, encode(c.version, c.bankMajor, c.seed), c.code);
    if ('typoSafe' in c) check(`${file} typoSafe ${c.code}`, isTypoSafe(c.code), c.typoSafe);
    checked++;
  }
  for (const p of v.parse) {
    const r = decode(p.input);
    const want = 'error' in p ? p.error : { version: p.version, major: p.bankMajor, seed: p.seed };
    check(`${file} parse ${JSON.stringify(p.input)}`, r, want);
    if (typeof r !== 'string') check(`${file} canonical ${p.input}`, encode(r.version, r.major, r.seed), p.code);
    checked++;
  }
  for (const s of v.selection) {
    const r = decode(s.code);
    if (typeof r === 'string') {
      check(`${file} selection code ${s.code}`, r, 'valid');
      continue;
    }
    check(`${file} selection ${s.code}`, select(practice.puzzles, r.version, r.major, r.seed), s.puzzleIds);
    checked++;
  }
  if (v.generator) {
    const rng = mulberry32(v.generator.prngSeed);
    const out: string[] = [];
    let skipped = 0;
    while (out.length < v.generator.codes.length) {
      const c = encode(2, v.generator.bankMajor, rng() & 0x1fffff);
      if (isTypoSafe(c)) out.push(c);
      else skipped++;
    }
    check(`${file} generator`, out, v.generator.codes);
    check(`${file} generator skipped`, skipped, v.generator.skippedUnsafe);
    checked++;
  }
}
if (failures > 0) {
  console.error(`${failures} mismatch(es)`);
  process.exit(1);
}
console.log(`OK ${checked} challenge-code vector checks match in TypeScript`);
