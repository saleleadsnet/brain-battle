// Loads a competitive puzzle pool into Firestore and publishes the next days.
//
//   npm run import-pool -- --project <id> --file private/pool.json [--write]
//
// --drafts instead of --write checks puzzles that are not approved yet.
// A project without "dev" in its id counts as production and also needs
// --production <id>. See import_rules.ts for what is refused.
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
import { couldBeCommitted, targetProblems } from './import_rules.ts';

const { values } = parseArgs({
  options: {
    project: { type: 'string' },
    file: { type: 'string' },
    write: { type: 'boolean', default: false },
    drafts: { type: 'boolean', default: false },
    production: { type: 'string' },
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
// --drafts checks unreviewed puzzles as if they were approved; only a check.
if (values.drafts && values.write) {
  console.error('--drafts only checks; approve the puzzles before writing them');
  process.exit(2);
}
if (values.drafts) for (const p of pool.puzzles) if ((p.status as string) === 'draft') p.status = 'approved';
const issues = checkPool(pool, banks);
issues.push(
  ...targetProblems({
    pool,
    testPool: readJson(new URL('../testdata/competitive_pool.test.json', import.meta.url)),
    project: values.project,
    emulator: Boolean(process.env.FIRESTORE_EMULATOR_HOST),
    couldBeCommitted: couldBeCommitted(values.file),
    write: values.write,
    confirmed: values.production,
  }),
);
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
  console.log(`Imported into ${values.project}. Published: ${days.join(', ') || 'nothing new'}`);
}
