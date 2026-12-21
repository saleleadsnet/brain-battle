// Loads a competitive puzzle pool into Firestore and publishes the next days.
//
//   npm run import-pool -- --project <id> --file private/pool.json [--write]
//
// Without --write it only checks the file. Uses the operator's own Google
// login (`gcloud auth application-default login`) or the emulator when
// FIRESTORE_EMULATOR_HOST is set; no key file is needed. Keep real pools in
// firebase/functions/private/, which git ignores: this repository is public.
import { readFileSync } from 'node:fs';
import { parseArgs } from 'node:util';
import { initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';
import { checkPool, writePool } from '../src/pool.ts';
import type { Pool } from '../src/pool.ts';
import { publishDailyChallenges } from '../src/publish.ts';

const { values } = parseArgs({
  options: {
    project: { type: 'string' },
    file: { type: 'string' },
    write: { type: 'boolean', default: false },
  },
});
if (!values.project || !values.file) {
  console.error('Usage: npm run import-pool -- --project <id> --file <pool.json> [--write]');
  process.exit(2);
}
const readJson = (path: string | URL) => JSON.parse(readFileSync(path, 'utf8'));
const pool = readJson(values.file) as Pool;
const banks = ['bank_v1.json', 'practice_v1.json'].map((f) =>
  readJson(new URL(`../../../app/assets/puzzles/${f}`, import.meta.url)),
);
const issues = checkPool(pool, banks);
const isTestPool = pool.bankVersion.startsWith('test') || pool.puzzles.some((p) => p.id.startsWith('tst'));
const emulator = Boolean(process.env.FIRESTORE_EMULATOR_HOST);
if (isTestPool && !emulator && !/(^|-)dev(-|$)/.test(values.project)) {
  issues.push('the test pool is public: it may only go to an emulator or a project with "dev" in its id');
}
if (issues.length > 0) {
  console.error(`FAIL ${issues.length} issue(s):\n  ${issues.join('\n  ')}`);
  process.exit(1);
}
console.log(`OK ${pool.puzzles.length} puzzles (${pool.bankVersion})`);
if (values.write) {
  initializeApp({ projectId: values.project });
  const db = getFirestore();
  await writePool(db, pool);
  const days = await publishDailyChallenges({ db, auth: getAuth(), now: () => new Date() });
  console.log(`Imported. Published: ${days.join(', ') || 'nothing new'}`);
}
