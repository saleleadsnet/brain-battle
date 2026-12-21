import 'models/answer.dart';
import 'models/puzzle.dart';
import 'models/puzzle_category.dart';
import 'models/puzzle_content.dart';
import 'scoring.dart';

/// Reaction trials faster than this are anticipations, not reactions, and
/// count as false starts (matches the server floor planned in GDD §6.4).
const int reactionMinValidMs = 100;

/// Reaction trials slower than this are misses (GDD §2).
const int reactionMaxValidMs = 1000;

/// Correctness of one answer as a fraction, plus the time that scoring uses.
class Grade {
  const Grade({required this.cNum, required this.cDen, this.timeOverrideMs});

  final int cNum;
  final int cDen;

  /// For Reaction: the median valid reaction time, which replaces the
  /// answer time in scoring.
  final int? timeOverrideMs;

  bool get isFullyCorrect => cNum == cDen;
  bool get isWrong => cNum == 0;
}

/// Grades [answer] against [puzzle]. A null answer (timeout) grades as 0.
Grade gradeAnswer(Puzzle puzzle, PlayerAnswer? answer) {
  switch (puzzle.answerFormat) {
    case AnswerFormat.mcq:
      final ok = answer is ChoiceAnswer && puzzle.accepted.contains(answer.option);
      return Grade(cNum: ok ? 1 : 0, cDen: 1);

    case AnswerFormat.singleTap:
      final ok = answer is TapAnswer && '${answer.cell}' == puzzle.accepted.first;
      return Grade(cNum: ok ? 1 : 0, cDen: 1);

    case AnswerFormat.multiSelect:
      final content = puzzle.content as MemoryGridContent;
      final targets = content.targets.toSet();
      if (answer is! MultiSelectAnswer) {
        return Grade(cNum: 0, cDen: targets.length);
      }
      final correct = answer.cells.where(targets.contains).length;
      final wrong = answer.cells.length - correct;
      final net = correct - wrong;
      return Grade(cNum: net < 0 ? 0 : net, cDen: targets.length);

    case AnswerFormat.reaction:
      final content = puzzle.content as ReactionContent;
      if (answer is! ReactionAnswer) return Grade(cNum: 0, cDen: content.trials);
      final valid = validReactionTimes(answer.trialsMs);
      return Grade(
        cNum: valid.length > content.trials ? content.trials : valid.length,
        cDen: content.trials,
        timeOverrideMs: integerMedian(valid) ?? reactionLimitMs,
      );
  }
}

/// Reaction times that count: not a false start, not anticipated, not missed.
List<int> validReactionTimes(List<int?> trialsMs) => [
  for (final t in trialsMs)
    if (t != null && t >= reactionMinValidMs && t <= reactionMaxValidMs) t,
];

/// The full outcome of one puzzle in a Daily 5.
class PuzzleOutcome {
  const PuzzleOutcome({
    required this.puzzleId,
    required this.category,
    required this.cNum,
    required this.cDen,
    required this.timeMs,
    required this.timedOut,
    required this.score,
  });

  final String puzzleId;
  final PuzzleCategory category;
  final int cNum;
  final int cDen;

  /// Time counted toward the total (answer time; Reaction: median).
  final int timeMs;
  final bool timedOut;
  final PuzzleScore score;

  bool get isFullyCorrect => !timedOut && cNum == cDen;

  /// The same outcome with the speed bonus removed: used when a Practice
  /// hint was taken or for the one Practice retry (GDD §5).
  PuzzleOutcome withoutSpeedBonus() => PuzzleOutcome(
    puzzleId: puzzleId,
    category: category,
    cNum: cNum,
    cDen: cDen,
    timeMs: timeMs,
    timedOut: timedOut,
    score: PuzzleScore(base: score.base, speed: 0),
  );

  /// What counts after a Practice retry, called on the retry with the [first]
  /// attempt: the more correct of the two answers with the higher of the two
  /// scores. A retry has no speed bonus, so without this a fast, partly
  /// correct first try would lose points to a perfect retry.
  PuzzleOutcome bestOf(PuzzleOutcome first) {
    final better = cNum * first.cDen >= first.cNum * cDen ? this : first;
    return better.withScore(score.total >= first.score.total ? score : first.score);
  }

  PuzzleOutcome withScore(PuzzleScore score) => PuzzleOutcome(
    puzzleId: puzzleId,
    category: category,
    cNum: cNum,
    cDen: cDen,
    timeMs: timeMs,
    timedOut: timedOut,
    score: score,
  );
}

/// Grades and scores one puzzle. [answerTimeMs] is the measured answer time
/// (monotonic, pauses excluded). [timedOut] forces zero.
PuzzleOutcome evaluatePuzzle({
  required Puzzle puzzle,
  required PlayerAnswer? answer,
  required int answerTimeMs,
  bool timedOut = false,
}) {
  final grade = timedOut
      ? Grade(cNum: 0, cDen: gradeAnswer(puzzle, null).cDen)
      : gradeAnswer(puzzle, answer);
  final isReaction = puzzle.answerFormat == AnswerFormat.reaction;
  final time = isReaction
      ? (grade.timeOverrideMs ?? reactionLimitMs)
      : answerTimeMs.clamp(0, puzzle.timeLimitMs);
  final score = scorePuzzle(
    cNum: grade.cNum,
    cDen: grade.cDen,
    timeMs: time,
    limitMs: isReaction ? reactionLimitMs : puzzle.timeLimitMs,
    parMs: isReaction ? reactionParMs : puzzle.parMs,
    timedOut: timedOut,
  );
  return PuzzleOutcome(
    puzzleId: puzzle.id,
    category: puzzle.category,
    cNum: grade.cNum,
    cDen: grade.cDen,
    timeMs: time,
    timedOut: timedOut,
    score: score,
  );
}
