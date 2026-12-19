import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../theme/brain_colors.dart';

enum AnswerOptionState { idle, selected, correct, incorrect, disabled }

/// Multiple-choice answer button (≥ 56 dp). Correct/incorrect states add an
/// icon and a text label so they never depend on colour alone.
class AnswerOption extends StatelessWidget {
  const AnswerOption({
    super.key,
    required this.label,
    required this.onTap,
    this.state = AnswerOptionState.idle,
    this.leading,
    this.semanticLabel,
  });

  final String label;
  final VoidCallback? onTap;
  final AnswerOptionState state;
  final Widget? leading;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (Color border, Color fill, IconData? icon, String? suffix) = switch (state) {
      AnswerOptionState.idle => (c.surfaceHigh, c.surface, null, null),
      AnswerOptionState.selected => (c.primary, c.surfaceHigh, Icons.radio_button_checked, null),
      AnswerOptionState.correct => (
        c.success,
        c.surface,
        Icons.check_circle_rounded,
        'correct answer',
      ),
      AnswerOptionState.incorrect => (
        c.error,
        c.surface,
        Icons.cancel_rounded,
        'your answer, incorrect',
      ),
      AnswerOptionState.disabled => (c.surfaceHigh, c.surface, null, null),
    };
    final iconColor = switch (state) {
      AnswerOptionState.correct => c.success,
      AnswerOptionState.incorrect => c.error,
      _ => c.primary,
    };
    final enabled = onTap != null && state != AnswerOptionState.disabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: [semanticLabel ?? label, ?suffix].join(', '),
      excludeSemantics: true,
      child: Material(
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.button),
          side: BorderSide(color: border, width: 2),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Insets.lg, vertical: Insets.md),
              child: Row(
                children: [
                  if (leading != null) ...[leading!, const SizedBox(width: Insets.md)],
                  Expanded(
                    child: Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: state == AnswerOptionState.disabled ? c.textMid : c.textHigh,
                      ),
                    ),
                  ),
                  if (icon != null) Icon(icon, color: iconColor),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
