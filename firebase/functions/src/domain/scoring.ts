// Port of app/lib/domain/scoring.dart (`scoringVersion: 1`), integer only.
// Pinned by shared-test-vectors/scoring_v1.json.

export const SCORING_VERSION = 1;
export const REACTION_PAR_MS = 250;
export const REACTION_LIMIT_MS = 800;

export interface PuzzleScore {
  base: number;
  speed: number;
}

export function scorePuzzle(p: {
  cNum: number;
  cDen: number;
  timeMs: number;
  limitMs: number;
  parMs: number;
  timedOut?: boolean;
}): PuzzleScore {
  if (p.cDen <= 0 || p.cNum < 0 || p.cNum > p.cDen) throw new RangeError('correctness');
  if (p.parMs >= p.limitMs) throw new RangeError('parMs must be < limitMs');
  if (p.timedOut || p.cNum === 0) return { base: 0, speed: 0 };
  const span = p.limitMs - p.parMs;
  const slack = Math.min(Math.max(p.limitMs - p.timeMs, 0), span);
  return {
    base: Math.floor((100 * p.cNum) / p.cDen),
    speed: Math.floor((100 * p.cNum * slack) / (p.cDen * span)),
  };
}

export function integerMedian(values: readonly number[]): number | null {
  if (values.length === 0) return null;
  const s = [...values].sort((a, b) => a - b);
  const mid = s.length >> 1;
  return s.length % 2 === 1 ? s[mid]! : Math.floor((s[mid - 1]! + s[mid]!) / 2);
}
