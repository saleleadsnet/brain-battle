import 'grading.dart';
import 'models/puzzle_category.dart';
import 'scoring.dart';

/// Totals for a finished (or partly finished) Daily 5 (GDD §5).
class DailySummary {
  DailySummary(List<PuzzleOutcome> outcomes) : outcomes = List.unmodifiable(outcomes);

  final List<PuzzleOutcome> outcomes;

  /// Sum of puzzle scores, 0–1000.
  int get totalScore => outcomes.fold(0, (sum, o) => sum + o.score.total);

  /// Puzzles answered fully correctly.
  int get correctCount => outcomes.where((o) => o.isFullyCorrect).length;

  /// Accuracy as a whole percentage of the five puzzles.
  int get accuracyPercent => outcomes.isEmpty ? 0 : (100 * correctCount) ~/ outcomes.length;

  /// Sum of answer times in ms (display phases excluded).
  int get totalTimeMs => outcomes.fold(0, (sum, o) => sum + o.timeMs);

  /// Score per category, in play order.
  Map<PuzzleCategory, int> get scoreByCategory => {
    for (final o in outcomes) o.category: o.score.total,
  };

  int get maxScore => outcomes.length * maxPuzzleScore;
}
