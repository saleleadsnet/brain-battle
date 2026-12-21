import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../domain/scoring.dart';

/// What a result card shows. Built only from stored results, so it can never
/// show a score the player did not get.
class ResultCardData {
  const ResultCardData({
    required this.title,
    required this.score,
    required this.correct,
    required this.total,
    required this.dateLabel,
    required this.message,
    this.streakDays,
    this.code,
    this.maxScore = maxDailyScore,
  });

  /// "Daily 5", "Practice · Memory", "Friend challenge".
  final String title;
  final int score;
  final int maxScore;
  final int correct;
  final int total;

  /// Daily streak; null for Practice and challenges (they don't affect it).
  final int? streakDays;

  /// Date shown on the card (Daily: the UTC puzzle day).
  final String dateLabel;

  /// Short challenge line, e.g. "Can you beat my score?".
  final String message;

  /// Challenge code in display form, if any; shown after [message].
  final String? code;

  int get accuracyPercent => total == 0 ? 0 : 100 * correct ~/ total;
}

/// Size of the card in logical pixels; rendered at 3× to 1080×1350 PNG.
const Size resultCardSize = Size(360, 450);
const double resultCardPixelRatio = 3;

/// The shareable result image (Brain Battle branding, score, accuracy,
/// streak, date and a challenge line) in a light or dark style.
class ResultCard extends StatelessWidget {
  const ResultCard({super.key, required this.data, required this.dark});

  final ResultCardData data;
  final bool dark;

  @override
  Widget build(BuildContext context) {
    final c = dark ? BrainColors.dark : BrainColors.light;
    final base = Theme.of(context).textTheme;
    TextStyle style(TextStyle? s, Color color) => (s ?? const TextStyle()).copyWith(color: color);
    // The card is a picture: its layout must not change with the player's
    // text size, so scaling is fixed here (the preview has its own label).
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: SizedBox.fromSize(
        size: resultCardSize,
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(Radii.card),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: dark ? [c.bg, c.surfaceHigh] : [c.surface, c.surfaceHigh],
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(Insets.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
                      child: Icon(Icons.psychology_alt_rounded, color: c.onPrimary, size: 26),
                    ),
                    const SizedBox(width: Insets.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Brain Battle', style: style(base.titleLarge, c.textHigh)),
                          Text('Daily Mind Arena', style: style(base.bodySmall, c.textMid)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.xl),
                Text(data.title, style: style(base.titleMedium, c.primary)),
                Text(data.dateLabel, style: style(base.bodySmall, c.textMid)),
                const Spacer(),
                Text(
                  '${data.score}',
                  key: const ValueKey('card-score'),
                  textAlign: TextAlign.center,
                  style: style(
                    base.displaySmall,
                    c.textHigh,
                  ).copyWith(fontSize: 72, fontWeight: FontWeight.w800, height: 1),
                ),
                Text(
                  'out of ${data.maxScore}',
                  textAlign: TextAlign.center,
                  style: style(base.bodyMedium, c.textMid),
                ),
                const Spacer(),
                Row(
                  children: [
                    Expanded(
                      child: _Stat(
                        colors: c,
                        icon: Icons.check_circle_rounded,
                        iconColor: c.success,
                        value: '${data.correct}/${data.total}',
                        label: '${data.accuracyPercent}% accuracy',
                      ),
                    ),
                    const SizedBox(width: Insets.md),
                    Expanded(
                      child: data.streakDays != null
                          ? _Stat(
                              colors: c,
                              icon: Icons.local_fire_department_rounded,
                              iconColor: c.error,
                              value: '${data.streakDays}',
                              label: data.streakDays == 1 ? 'day streak' : 'days streak',
                            )
                          : _Stat(
                              colors: c,
                              icon: Icons.fitness_center_rounded,
                              iconColor: c.accent,
                              value: data.code == null ? 'Practice' : 'Challenge',
                              label: 'not Daily',
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.lg),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: Insets.md, vertical: Insets.sm),
                  decoration: BoxDecoration(
                    color: c.primary,
                    borderRadius: BorderRadius.circular(Radii.chip),
                  ),
                  child: Text(
                    data.code == null ? data.message : '${data.message} ${data.code}',
                    textAlign: TextAlign.center,
                    style: style(base.labelLarge, c.onPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.colors,
    required this.icon,
    required this.iconColor,
    required this.value,
    required this.label,
  });

  final BrainColors colors;
  final IconData icon;
  final Color iconColor;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(Insets.md),
      decoration: BoxDecoration(
        color: colors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(Radii.chip),
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: Insets.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(color: colors.textHigh),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(color: colors.textMid),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders the [RepaintBoundary] under [key] to PNG bytes.
Future<Uint8List> renderBoundaryToPng(
  GlobalKey key, {
  double pixelRatio = resultCardPixelRatio,
}) async {
  final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  final image = await boundary.toImage(pixelRatio: pixelRatio);
  try {
    final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw StateError('PNG encoding failed');
    return bytes.buffer.asUint8List();
  } finally {
    image.dispose();
  }
}
