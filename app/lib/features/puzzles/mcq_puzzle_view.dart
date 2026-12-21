import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/widgets/answer_option.dart';
import '../../app/widgets/common.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';

/// Multiple-choice puzzle: select an option, then submit.
class McqPuzzleView extends StatefulWidget {
  const McqPuzzleView({
    super.key,
    required this.puzzle,
    required this.onSubmit,
    this.large = false,
    this.prompt,
    this.optionLeading,
    this.ruledOut,
  });

  final Puzzle puzzle;
  final ValueChanged<PlayerAnswer> onSubmit;

  /// Large prompt text (number sequences).
  final bool large;

  /// Overrides the puzzle prompt (Memory sequence question).
  final String? prompt;

  /// Optional icon for each option (Memory sequence shapes).
  final Widget Function(String option)? optionLeading;

  /// Option removed by a Practice hint: shown disabled and not selectable.
  final String? ruledOut;

  @override
  State<McqPuzzleView> createState() => _McqPuzzleViewState();
}

class _McqPuzzleViewState extends State<McqPuzzleView> {
  String? _selected;

  @override
  void didUpdateWidget(McqPuzzleView old) {
    super.didUpdateWidget(old);
    if (widget.ruledOut != null && _selected == widget.ruledOut) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Insets.lg),
                Text(
                  widget.prompt ?? widget.puzzle.prompt,
                  style: widget.large ? text.headlineMedium : text.headlineSmall,
                  textAlign: widget.large ? TextAlign.center : TextAlign.start,
                ),
                const SizedBox(height: Insets.xl),
                for (final option in widget.puzzle.options) ...[
                  AnswerOption(
                    key: ValueKey('option-$option'),
                    label: option,
                    leading: widget.optionLeading?.call(option),
                    semanticLabel: option == widget.ruledOut ? '$option, ruled out by hint' : null,
                    state: option == widget.ruledOut
                        ? AnswerOptionState.disabled
                        : (option == _selected
                              ? AnswerOptionState.selected
                              : AnswerOptionState.idle),
                    onTap: option == widget.ruledOut
                        ? null
                        : () => setState(() => _selected = option),
                  ),
                  const SizedBox(height: Insets.md),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.sm),
        PrimaryButton(
          key: const ValueKey('submit'),
          label: 'Submit',
          onPressed: _selected == null ? null : () => widget.onSubmit(ChoiceAnswer(_selected!)),
        ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}
