// What import_pool.ts refuses, apart from faulty puzzles.
import { spawnSync } from 'node:child_process';
import { dirname, resolve } from 'node:path';
import type { Pool } from '../src/pool.ts';
import { contentKey } from '../src/domain/puzzle.ts';

export const isDevProject = (id: string): boolean => id.split('-').includes('dev');

/** True if [file] lies in a Git repository that does not ignore it. */
export function couldBeCommitted(file: string): boolean {
  const path = resolve(file);
  const git = (...args: string[]) => spawnSync('git', ['-C', dirname(path), ...args], { stdio: 'ignore' }).status;
  if (git('rev-parse', '--is-inside-work-tree') !== 0) return false;
  if (git('ls-files', '--error-unmatch', path) === 0) return true; // Already tracked.
  return git('check-ignore', '-q', path) !== 0;
}

/** Reasons why [pool] may not go to [project]. */
export function targetProblems(o: {
  pool: Pool;
  testPool: Pool;
  project: string;
  emulator: boolean;
  couldBeCommitted: boolean;
  write: boolean;
  confirmed: string | undefined;
}): string[] {
  const issues: string[] = [];
  // Renaming the version or the ids does not make public puzzles private.
  const known = new Set(o.testPool.puzzles.map(contentKey));
  const testPuzzles = o.pool.puzzles.filter((p) => String(p.id).startsWith('tst') || known.has(contentKey(p)));
  const isTest = testPuzzles.length > 0 || String(o.pool.bankVersion).startsWith('test');
  const production = !o.emulator && !isDevProject(o.project);
  if (isTest && production) {
    issues.push('test puzzles are public: they may only go to an emulator or a project with "dev" in its id');
  }
  if (testPuzzles.length < o.pool.puzzles.length && o.couldBeCommitted) {
    issues.push('this file holds real puzzles and Git would commit it: move it to firebase/functions/private/');
  }
  if (production && o.write && o.confirmed !== o.project) {
    issues.push(`writing to production needs --production ${o.project}`);
  }
  return issues;
}
