import 'package:material_ui/material_ui.dart';

import '../../domain/models/puzzle_category.dart';
import '../theme/app_theme.dart';
import '../theme/brain_colors.dart';

/// Centres content in a max-width column with safe-area padding.
class ContentFrame extends StatelessWidget {
  const ContentFrame({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxContentWidth),
          child: Padding(
            padding: padding ?? const EdgeInsets.symmetric(horizontal: Insets.lg),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Full-width 56 dp main action.
class PrimaryButton extends StatelessWidget {
  const PrimaryButton({super.key, required this.label, required this.onPressed, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return icon == null
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : FilledButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label));
  }
}

/// Full-width 56 dp secondary action.
class SecondaryButton extends StatelessWidget {
  const SecondaryButton({super.key, required this.label, required this.onPressed, this.icon});

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return icon == null
        ? OutlinedButton(onPressed: onPressed, child: Text(label))
        : OutlinedButton.icon(onPressed: onPressed, icon: Icon(icon), label: Text(label));
  }
}

/// Icon carrying each category's meaning; colour is secondary (UI_UX_SPEC §1).
IconData categoryIcon(PuzzleCategory c) => switch (c) {
  PuzzleCategory.memory => Icons.psychology_rounded,
  PuzzleCategory.numberLogic => Icons.tag_rounded,
  PuzzleCategory.oddOneOut => Icons.visibility_rounded,
  PuzzleCategory.logic => Icons.extension_rounded,
  PuzzleCategory.reaction => Icons.bolt_rounded,
};

/// One-line rule shown on the puzzle intro.
String categoryRule(PuzzleCategory c) => switch (c) {
  PuzzleCategory.memory => 'Memorize what you see. It disappears in a few seconds.',
  PuzzleCategory.numberLogic => 'Find the number or sign that fits the pattern.',
  PuzzleCategory.oddOneOut => 'Spot the one tile that is different.',
  PuzzleCategory.logic => 'Read carefully and pick the answer that must be true.',
  PuzzleCategory.reaction => 'Tap the moment the target appears, 5 times.',
};

/// Icon + category name chip.
class CategoryChip extends StatelessWidget {
  const CategoryChip({super.key, required this.category});

  final PuzzleCategory category;

  @override
  Widget build(BuildContext context) {
    final color = context.colors.category(category);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: Insets.sm),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(Radii.chip),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(categoryIcon(category), color: color, size: 20),
          const SizedBox(width: Insets.sm),
          Flexible(
            child: Text(
              category.label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small labelled statistic.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.iconColor,
    this.caption,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? iconColor;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return MergeSemantics(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: iconColor ?? context.colors.textMid, size: 20),
                  const SizedBox(width: Insets.sm),
                  Flexible(child: Text(label, style: text.bodySmall)),
                ],
              ),
              const SizedBox(height: Insets.sm),
              Text(value, style: text.headlineSmall),
              if (caption != null) Text(caption!, style: text.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// "n/5" progress as dots, with a text label for screen readers.
class ProgressDots extends StatelessWidget {
  const ProgressDots({super.key, required this.current, required this.total});

  /// Zero-based index of the current puzzle.
  final int current;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      label: 'Puzzle ${current + 1} of $total',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == current ? 22 : 10,
              height: 10,
              decoration: BoxDecoration(
                color: i <= current ? c.primary : c.surfaceHigh,
                borderRadius: BorderRadius.circular(5),
              ),
            ),
          const SizedBox(width: Insets.sm),
          Text('${current + 1}/$total', style: Theme.of(context).textTheme.labelLarge),
        ],
      ),
    );
  }
}

/// Time bar with numeric seconds (accessibility: not colour-only).
class PuzzleTimerBar extends StatelessWidget {
  const PuzzleTimerBar({super.key, required this.elapsedMs, required this.limitMs});

  final int elapsedMs;
  final int limitMs;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final remainingMs = (limitMs - elapsedMs).clamp(0, limitMs);
    final fraction = limitMs == 0 ? 0.0 : remainingMs / limitMs;
    final seconds = (remainingMs / 1000).ceil();
    final low = fraction < 0.2;
    return Semantics(
      label: '$seconds seconds left',
      excludeSemantics: true,
      child: Row(
        children: [
          Icon(Icons.timer_outlined, size: 20, color: low ? c.error : c.textMid),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 10,
                backgroundColor: c.surfaceHigh,
                color: low ? c.error : c.primary,
              ),
            ),
          ),
          const SizedBox(width: Insets.sm),
          SizedBox(
            width: 44,
            child: Text(
              '${seconds}s',
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelLarge,
            ),
          ),
        ],
      ),
    );
  }
}

/// Loading / error placeholder with optional retry.
class StateView extends StatelessWidget {
  const StateView.loading({super.key}) : icon = null, title = null, message = null, onRetry = null;

  const StateView.error({
    super.key,
    this.title = 'Something went wrong',
    required this.message,
    this.onRetry,
  }) : icon = Icons.error_outline_rounded;

  final IconData? icon;
  final String? title;
  final String? message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    if (icon == null) {
      return const Center(child: CircularProgressIndicator(semanticsLabel: 'Loading'));
    }
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Insets.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: context.colors.error),
            const SizedBox(height: Insets.lg),
            Text(title!, style: text.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: Insets.sm),
            Text(message!, style: text.bodyMedium, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: Insets.xl),
              SecondaryButton(label: 'Try again', onPressed: onRetry),
            ],
          ],
        ),
      ),
    );
  }
}
