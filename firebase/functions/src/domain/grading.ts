// Port of app/lib/domain/grading.dart plus the server's timing rules
// (GDD §6.4). Pinned by shared-test-vectors/grading_v1.json.
import type { PublicPuzzle } from './puzzle.ts';
import { displayMs } from './puzzle.ts';
import { integerMedian, REACTION_LIMIT_MS, REACTION_PAR_MS, scorePuzzle } from './scoring.ts';

/** Network slack given to the player on every answer. */
export const GRACE_MS = 3000;
export const REACTION_MIN_VALID_MS = 100;
export const REACTION_MAX_VALID_MS = 1000;
/** The app shows each reaction result this long before the next trial. */
export const REACTION_RESULT_MS = 700;

export type Answer =
  | { kind: 'choice'; option: string }
  | { kind: 'multi'; cells: number[] }
  | { kind: 'tap'; cell: number }
  | { kind: 'reaction'; trialsMs: (number | null)[] };

export interface Outcome {
  puzzleId: string;
  category: string;
  cNum: number;
  cDen: number;
  timeMs: number;
  timedOut: boolean;
  base: number;
  speed: number;
}

const isInt = (v: unknown, min: number, max: number): v is number =>
  Number.isInteger(v) && (v as number) >= min && (v as number) <= max;

/** Parses a client answer strictly; null means "not a possible answer". */
export function parseAnswer(p: PublicPuzzle, raw: unknown): Answer | null {
  if (typeof raw !== 'object' || raw === null || Array.isArray(raw)) return null;
  const a = raw as Record<string, unknown>;
  switch (p.answerFormat) {
    case 'mcq':
      return a.kind === 'choice' && typeof a.option === 'string' && p.options.includes(a.option)
        ? { kind: 'choice', option: a.option }
        : null;
    case 'single_tap':
      return a.kind === 'tap' && isInt(a.cell, 0, p.content.cells.length - 1)
        ? { kind: 'tap', cell: a.cell }
        : null;
    case 'multi_select': {
      const cells = a.cells;
      const max = p.content.rows * p.content.cols - 1;
      if (a.kind !== 'multi' || !Array.isArray(cells)) return null;
      // The app never lets a player pick more tiles than there are targets.
      if (cells.length > p.content.targets.length || new Set(cells).size !== cells.length) return null;
      return cells.every((c) => isInt(c, 0, max)) ? { kind: 'multi', cells: [...cells] } : null;
    }
    case 'reaction': {
      const t = a.trialsMs;
      if (a.kind !== 'reaction' || !Array.isArray(t) || t.length !== p.content.delaysMs.length) return null;
      return t.every((x) => x === null || isInt(x, 0, 5000)) ? { kind: 'reaction', trialsMs: [...t] } : null;
    }
  }
}

export function validReactionTimes(trials: readonly (number | null)[]): number[] {
  return trials.filter((t): t is number => t !== null && t >= REACTION_MIN_VALID_MS && t <= REACTION_MAX_VALID_MS);
}

/** Correctness as a fraction; [accepted] comes from the server-only key. */
export function grade(p: PublicPuzzle, accepted: readonly string[], answer: Answer | null): { cNum: number; cDen: number } {
  switch (p.answerFormat) {
    case 'mcq':
      return { cNum: answer?.kind === 'choice' && accepted.includes(answer.option) ? 1 : 0, cDen: 1 };
    case 'single_tap':
      return { cNum: answer?.kind === 'tap' && String(answer.cell) === accepted[0] ? 1 : 0, cDen: 1 };
    case 'multi_select': {
      const cells = answer?.kind === 'multi' ? answer.cells : [];
      const correct = cells.filter((c) => accepted.includes(String(c))).length;
      return { cNum: Math.max(0, 2 * correct - cells.length), cDen: accepted.length };
    }
    case 'reaction': {
      const n = answer?.kind === 'reaction' ? validReactionTimes(answer.trialsMs).length : 0;
      return { cNum: n, cDen: p.content.delaysMs.length };
    }
  }
}

/** Shortest time in which these reaction trials can have been played. */
function minReactionMs(p: PublicPuzzle, trials: readonly (number | null)[]): number {
  return trials.reduce<number>(
    (sum, t, i) => sum + REACTION_RESULT_MS + (t === null ? 0 : p.content.delaysMs[i] + t),
    0,
  );
}

/**
 * Grades and scores one answer. The client's own time is only a claim:
 * it can never be better than what the server observed (minus the display
 * time and [GRACE_MS]), and never longer than it either.
 */
export function evaluate(p: PublicPuzzle, accepted: readonly string[], input: {
  answer: Answer | null;
  clientMs: number;
  serverElapsedMs: number;
}): { outcome: Outcome; flags: string[] } {
  const flags: string[] = [];
  let answer = input.answer;
  let timeMs: number;
  let timedOut = answer === null;

  if (p.answerFormat === 'reaction') {
    if (answer?.kind === 'reaction' && minReactionMs(p, answer.trialsMs) > input.serverElapsedMs + 1000) {
      flags.push('impossible_reaction');
      answer = null;
      timedOut = true;
    }
    const valid = answer?.kind === 'reaction' ? validReactionTimes(answer.trialsMs) : [];
    timeMs = integerMedian(valid) ?? REACTION_LIMIT_MS;
  } else {
    const floor = input.serverElapsedMs - displayMs(p) - GRACE_MS;
    const ceiling = input.serverElapsedMs + GRACE_MS;
    timeMs = input.clientMs;
    if (timeMs < floor) {
      flags.push('timing_raised');
      timeMs = floor;
    }
    if (timeMs > ceiling) {
      flags.push('timing_clamped');
      timeMs = ceiling;
    }
    if (floor >= p.timeLimitMs && !timedOut) {
      flags.push('late');
      timedOut = true;
    }
    timeMs = Math.min(Math.max(timeMs, 0), p.timeLimitMs);
  }

  const { cNum, cDen } = grade(p, accepted, timedOut ? null : answer);
  const isReaction = p.answerFormat === 'reaction';
  const score = scorePuzzle({
    cNum,
    cDen,
    timeMs,
    limitMs: isReaction ? REACTION_LIMIT_MS : p.timeLimitMs,
    parMs: isReaction ? REACTION_PAR_MS : p.parMs,
    timedOut,
  });
  return { outcome: { puzzleId: p.id, category: p.category, cNum, cDen, timeMs, timedOut, ...score }, flags };
}
