import 'package:material_ui/material_ui.dart';

import '../../domain/hints.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import 'mcq_puzzle_view.dart';
import 'memory_puzzle_view.dart';
import 'odd_one_out_view.dart';
import 'reaction_puzzle_view.dart';

/// Picks the view for a puzzle's category/content.
class PuzzleView extends StatelessWidget {
  const PuzzleView({
    super.key,
    required this.puzzle,
    required this.paused,
    required this.answerPhaseStarted,
    required this.onSubmit,
    required this.onAnswerPhase,
    this.hint,
  });

  final Puzzle puzzle;
  final bool paused;
  final bool answerPhaseStarted;
  final ValueChanged<PlayerAnswer> onSubmit;
  final VoidCallback onAnswerPhase;

  /// Practice hint in effect (null in the Daily 5 and challenges).
  final Hint? hint;

  @override
  Widget build(BuildContext context) {
    final content = puzzle.content;
    return switch (content) {
      MemoryGridContent() => MemoryGridView(
        puzzle: puzzle,
        content: content,
        paused: paused,
        answerPhaseStarted: answerPhaseStarted,
        onAnswerPhase: onAnswerPhase,
        onSubmit: onSubmit,
        hintCell: switch (hint) {
          RevealCellHint(:final cell) => cell,
          _ => null,
        },
      ),
      MemorySequenceContent() => MemorySequenceView(
        puzzle: puzzle,
        content: content,
        paused: paused,
        answerPhaseStarted: answerPhaseStarted,
        onAnswerPhase: onAnswerPhase,
        onSubmit: onSubmit,
        ruledOut: _ruledOut,
      ),
      OddOneOutContent() => OddOneOutView(puzzle: puzzle, content: content, onSubmit: onSubmit),
      ReactionContent() => ReactionPuzzleView(
        puzzle: puzzle,
        content: content,
        paused: paused,
        onSubmit: onSubmit,
      ),
      TextContent() => McqPuzzleView(
        puzzle: puzzle,
        onSubmit: onSubmit,
        large: puzzle.category == PuzzleCategory.numberLogic,
        ruledOut: _ruledOut,
      ),
    };
  }

  String? get _ruledOut => switch (hint) {
    RemoveOptionHint(:final option) => option,
    _ => null,
  };
}
