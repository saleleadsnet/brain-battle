import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';

/// Time rule shown before a puzzle whose content is already known.
String puzzleLimitText(Puzzle p) => p.category == PuzzleCategory.reaction
    ? '5 taps · each counts if under 1 second'
    : 'Time limit ${p.timeLimitMs ~/ 1000} s · full speed bonus under ${p.parMs ~/ 1000} s';

/// The screen before each puzzle: category, rule, limits and Start.
class PuzzleIntroView extends StatelessWidget {
  const PuzzleIntroView({
    super.key,
    required this.category,
    required this.progress,
    required this.limitText,
    required this.onStart,
    this.banner,
    this.bannerIcon = Icons.restore_rounded,
    this.footnote,
  });

  final PuzzleCategory category;

  /// E.g. "Puzzle 2 of 5".
  final String progress;
  final String limitText;

  /// Null while the puzzle is being opened.
  final VoidCallback? onStart;

  /// A notice above the category, e.g. after resuming.
  final String? banner;
  final IconData bannerIcon;
  final String? footnote;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final color = c.category(category);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: Insets.xl),
                if (banner != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Insets.lg),
                    child: Card(
                      child: ListTile(
                        leading: Icon(bannerIcon, color: c.primary),
                        title: Text(banner!, style: text.bodyLarge),
                      ),
                    ),
                  ),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(categoryIcon(category), size: 56, color: color),
                ),
                const SizedBox(height: Insets.xl),
                Text(progress, style: text.bodyMedium, textAlign: TextAlign.center),
                const SizedBox(height: Insets.xs),
                Text(category.label, style: text.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: Insets.md),
                Text(categoryRule(category), style: text.bodyLarge, textAlign: TextAlign.center),
                const SizedBox(height: Insets.lg),
                Text(limitText, style: text.bodyMedium, textAlign: TextAlign.center),
                if (footnote != null) ...[
                  const SizedBox(height: Insets.md),
                  Text(footnote!, style: text.bodySmall, textAlign: TextAlign.center),
                ],
              ],
            ),
          ),
        ),
        PrimaryButton(
          key: const ValueKey('start'),
          label: 'Start',
          onPressed: onStart,
          icon: Icons.play_arrow_rounded,
        ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}
