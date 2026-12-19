import 'models/puzzle.dart';
import 'models/puzzle_content.dart';

/// A Practice hint (GDD §5: a hint sets that puzzle's speed bonus to 0).
sealed class Hint {
  const Hint();

  /// One line shown above the puzzle.
  String get message;
}

/// Multiple choice: one wrong option is ruled out.
class RemoveOptionHint extends Hint {
  const RemoveOptionHint(this.option);
  final String option;

  @override
  String get message => 'Hint: "$option" is not the answer.';
}

/// Memory grid: one star tile is selected for you.
class RevealCellHint extends Hint {
  const RevealCellHint(this.cell);
  final int cell;

  @override
  String get message => 'Hint: one star tile is already selected for you.';
}

/// Odd-One-Out: the row of the odd tile.
class OddRowHint extends Hint {
  const OddRowHint(this.row);

  /// 0-based row from the top.
  final int row;

  @override
  String get message => 'Hint: the different tile is in row ${row + 1} (counting from the top).';
}

/// The hint for [puzzle], or null where hints make no sense (Reaction).
/// Deterministic, so the same puzzle always gives the same hint.
Hint? hintFor(Puzzle puzzle) {
  final content = puzzle.content;
  switch (content) {
    case ReactionContent():
      return null;
    case MemoryGridContent():
      return RevealCellHint(content.targets.reduce((a, b) => a < b ? a : b));
    case OddOneOutContent():
      final odd = content.computeOddIndex();
      return odd == null ? null : OddRowHint(odd ~/ content.size);
    case MemorySequenceContent() || TextContent():
      // The last wrong option in the listed order.
      final wrong = puzzle.options.where((o) => !puzzle.accepted.contains(o)).toList();
      return wrong.isEmpty ? null : RemoveOptionHint(wrong.last);
  }
}
