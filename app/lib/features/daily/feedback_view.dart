import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/shape_view.dart';
import '../../domain/grading.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import '../../domain/models/shape_spec.dart';
import '../puzzles/memory_puzzle_view.dart';
import '../puzzles/odd_one_out_view.dart';

/// After each answer: result with icon + words, points, the correct answer
/// (shown only after submission) and the explanation (GDD §6.1).
class FeedbackView extends StatefulWidget {
  const FeedbackView({
    super.key,
    required this.puzzle,
    required this.outcome,
    required this.answer,
    required this.isLast,
    required this.onNext,
    this.onRetry,
    this.note,
    this.hiddenAnswerText,
  });

  final Puzzle puzzle;
  final PuzzleOutcome outcome;
  final PlayerAnswer? answer;
  final bool isLast;
  final VoidCallback onNext;

  /// Practice only: offers "Try again" before the answer is revealed. Once
  /// the player chooses "Show answer", the retry is no longer offered.
  final VoidCallback? onRetry;

  /// Extra line under the points, e.g. "Hint used: no speed bonus".
  final String? note;

  /// Verified play: shown instead of the correct answer and explanation,
  /// which the server keeps to itself while the set can still be played.
  final String? hiddenAnswerText;

  @override
  State<FeedbackView> createState() => _FeedbackViewState();
}

class _FeedbackViewState extends State<FeedbackView> {
  bool _revealed = false;

  Puzzle get puzzle => widget.puzzle;
  PuzzleOutcome get outcome => widget.outcome;
  PlayerAnswer? get answer => widget.answer;

  @override
  Widget build(BuildContext context) {
    // With a retry on offer the answer stays hidden until the player gives up.
    final offerRetry = widget.onRetry != null && !_revealed;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final (IconData icon, Color color, String title) = outcome.timedOut
        ? (Icons.timer_off_rounded, c.error, 'Time\'s up')
        : outcome.isFullyCorrect
        ? (Icons.check_circle_rounded, c.success, 'Correct')
        : outcome.cNum > 0
        ? (Icons.adjust_rounded, c.primary, 'Partly correct')
        : (Icons.cancel_rounded, c.error, 'Not quite');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Insets.xl),
                Semantics(
                  liveRegion: true,
                  child: Row(
                    children: [
                      Icon(icon, color: color, size: 40),
                      const SizedBox(width: Insets.md),
                      Expanded(child: Text(title, style: text.headlineMedium)),
                      Text(
                        '+${outcome.score.total}',
                        key: const ValueKey('points'),
                        style: text.headlineMedium?.copyWith(color: c.primary),
                        semanticsLabel: '${outcome.score.total} points',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  'Accuracy ${outcome.score.base} + speed ${outcome.score.speed}',
                  style: text.bodyMedium,
                ),
                if (widget.note != null) ...[
                  const SizedBox(height: Insets.xs),
                  Text(widget.note!, key: const ValueKey('feedback-note'), style: text.bodyMedium),
                ],
                const SizedBox(height: Insets.xl),
                if (offerRetry)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.lg),
                      child: Text(
                        'Want another go? A retry has no speed bonus, and your better '
                        'score counts. '
                        'Or show the answer and move on.',
                        style: text.bodyLarge,
                      ),
                    ),
                  )
                else
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(Insets.lg),
                      child: widget.hiddenAnswerText != null
                          ? Text(widget.hiddenAnswerText!, style: text.bodyLarge)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _CorrectAnswer(puzzle: puzzle, outcome: outcome, answer: answer),
                                const SizedBox(height: Insets.md),
                                Text(puzzle.explanation, style: text.bodyLarge),
                              ],
                            ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.sm),
        if (offerRetry) ...[
          PrimaryButton(
            key: const ValueKey('retry'),
            label: 'Try again',
            icon: Icons.replay_rounded,
            onPressed: widget.onRetry,
          ),
          const SizedBox(height: Insets.sm),
          SecondaryButton(
            key: const ValueKey('show-answer'),
            label: 'Show answer',
            onPressed: () => setState(() => _revealed = true),
          ),
        ] else
          PrimaryButton(
            key: const ValueKey('next'),
            label: widget.isLast ? 'See results' : 'Next puzzle',
            onPressed: widget.onNext,
          ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}

class _CorrectAnswer extends StatelessWidget {
  const _CorrectAnswer({required this.puzzle, required this.outcome, required this.answer});

  final Puzzle puzzle;
  final PuzzleOutcome outcome;
  final PlayerAnswer? answer;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final content = puzzle.content;
    switch (content) {
      case MemoryGridContent():
        final picked = answer is MultiSelectAnswer ? (answer as MultiSelectAnswer).cells : <int>{};
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You found ${outcome.cNum == outcome.cDen ? 'all' : 'net ${outcome.cNum} of'} '
              '${outcome.cDen} stars',
              style: text.titleMedium,
            ),
            const SizedBox(height: Insets.md),
            SizedBox(
              height: 200,
              child: MemoryGrid(
                content: content,
                showTargets: false,
                selected: picked,
                review: true,
                maxSize: 200,
              ),
            ),
          ],
        );
      case OddOneOutContent():
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('The odd tile:', style: text.titleMedium),
            const SizedBox(height: Insets.md),
            SizedBox(
              height: 200,
              child: ShapeGrid(
                content: content,
                highlight: content.computeOddIndex(),
                maxSize: 200,
              ),
            ),
          ],
        );
      case ReactionContent():
        final trials = answer is ReactionAnswer
            ? (answer as ReactionAnswer).trialsMs
            : const <int?>[];
        final valid = validReactionTimes(trials);
        return Text(
          valid.isEmpty
              ? 'No valid taps this time.'
              : 'Median reaction ${outcome.timeMs} ms · ${valid.length}/${content.trials} valid taps',
          style: text.titleMedium,
        );
      case MemorySequenceContent():
        final kind = ShapeKind.tryParse(puzzle.accepted.single)!;
        // Wrap, not Row: at large text sizes the name moves to the next line
        // instead of overflowing.
        return Wrap(
          spacing: Insets.sm,
          runSpacing: Insets.xs,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Answer:', style: text.titleMedium),
            ShapeView(
              spec: ShapeSpec(kind: kind),
              color: c.category(PuzzleCategory.memory),
              size: 32,
            ),
            Text(kind.id, style: text.titleMedium),
          ],
        );
      case TextContent():
        final mine = answer is ChoiceAnswer ? (answer as ChoiceAnswer).option : null;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Answer: ${puzzle.accepted.single}', style: text.titleMedium),
            if (mine != null && mine != puzzle.accepted.single)
              Text('You chose: $mine', style: text.bodyMedium),
          ],
        );
    }
  }
}
