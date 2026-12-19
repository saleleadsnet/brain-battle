/// Deterministic integer scoring, GDD §5 (`scoringVersion: 1`).
///
/// Pure Dart with integer arithmetic only, so the Phase 3 TypeScript port
/// gives identical results (checked against `shared-test-vectors/`).
library;

const int scoringVersion = 1;

/// Maximum points for one puzzle (100 correctness + 100 speed).
const int maxPuzzleScore = 200;

/// Maximum Daily 5 score.
const int maxDailyScore = 5 * maxPuzzleScore;

/// Reaction/Speed uses fixed par and limit on the median reaction time.
const int reactionParMs = 250;
const int reactionLimitMs = 800;

class PuzzleScore {
  const PuzzleScore({required this.base, required this.speed});

  final int base;
  final int speed;

  int get total => base + speed;

  @override
  String toString() => 'PuzzleScore(base: $base, speed: $speed)';
}

/// Scores one puzzle.
///
/// [cNum]/[cDen] is the correctness fraction in [0, 1]. [timeMs] is the
/// answer time (for Reaction: the median valid reaction time). [limitMs] and
/// [parMs] come from the puzzle record. A timed-out or skipped puzzle scores
/// zero.
PuzzleScore scorePuzzle({
  required int cNum,
  required int cDen,
  required int timeMs,
  required int limitMs,
  required int parMs,
  bool timedOut = false,
}) {
  if (cDen <= 0) throw ArgumentError.value(cDen, 'cDen', 'must be > 0');
  if (cNum < 0 || cNum > cDen) {
    throw ArgumentError.value(cNum, 'cNum', 'must be within 0..cDen');
  }
  if (parMs >= limitMs) {
    throw ArgumentError('parMs ($parMs) must be < limitMs ($limitMs)');
  }
  if (timedOut || cNum == 0) return const PuzzleScore(base: 0, speed: 0);

  final base = (100 * cNum) ~/ cDen;
  final span = limitMs - parMs;
  final slack = (limitMs - timeMs).clamp(0, span);
  final speed = (100 * cNum * slack) ~/ (cDen * span);
  return PuzzleScore(base: base, speed: speed);
}

/// Integer median of [values] (floor of the mean of the two middle values
/// for even counts). Returns null for an empty list.
int? integerMedian(List<int> values) {
  if (values.isEmpty) return null;
  final sorted = List<int>.of(values)..sort();
  final mid = sorted.length ~/ 2;
  if (sorted.length.isOdd) return sorted[mid];
  return (sorted[mid - 1] + sorted[mid]) ~/ 2;
}
