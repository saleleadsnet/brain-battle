import 'package:material_ui/material_ui.dart';

import '../../domain/models/puzzle_category.dart';

/// Design tokens from UI_UX_SPEC §2. A few values differ from the Phase 0
/// table so that every text/icon pair meets WCAG 2.2 AA; the changes are
/// recorded in UI_UX_SPEC.md ("Phase 1 contrast adjustments") and checked by
/// test/app/contrast_test.dart.
@immutable
class BrainColors extends ThemeExtension<BrainColors> {
  const BrainColors({
    required this.bg,
    required this.surface,
    required this.surfaceHigh,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.onAccent,
    required this.success,
    required this.error,
    required this.textHigh,
    required this.textMid,
    required this.categories,
  });

  final Color bg;
  final Color surface;

  /// Slightly raised surface for selected/idle answer tiles.
  final Color surfaceHigh;
  final Color primary;
  final Color onPrimary;
  final Color accent;
  final Color onAccent;
  final Color success;
  final Color error;
  final Color textHigh;
  final Color textMid;
  final Map<PuzzleCategory, Color> categories;

  static const dark = BrainColors(
    bg: Color(0xFF12122A),
    surface: Color(0xFF1E1E3F),
    surfaceHigh: Color(0xFF2A2A55),
    primary: Color(0xFF7552FF), // spec #7C5CFF: 4.35:1 with white, raised to 4.76:1
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFFFC83D),
    onAccent: Color(0xFF12122A),
    success: Color(0xFF34D399),
    error: Color(0xFFF87171),
    textHigh: Color(0xFFFFFFFF),
    textMid: Color(0xFFB8B8D9),
    categories: {
      PuzzleCategory.memory: Color(0xFF38BDF8),
      PuzzleCategory.numberLogic: Color(0xFFA78BFA),
      PuzzleCategory.oddOneOut: Color(0xFFF472B6),
      PuzzleCategory.logic: Color(0xFF34D399),
      PuzzleCategory.reaction: Color(0xFFFBBF24),
    },
  );

  static const light = BrainColors(
    bg: Color(0xFFF7F7FC),
    surface: Color(0xFFFFFFFF),
    surfaceHigh: Color(0xFFEDEBFA),
    primary: Color(0xFF5B3DF5),
    onPrimary: Color(0xFFFFFFFF),
    accent: Color(0xFFE0A100),
    onAccent: Color(0xFF14142B),
    success: Color(0xFF047857), // spec #059669: 3.77:1 on white, raised to 5.48:1
    error: Color(0xFFDC2626),
    textHigh: Color(0xFF14142B),
    textMid: Color(0xFF4E4B66),
    // The dark-theme category hues are under 3:1 on white, so the light
    // theme uses deeper shades of the same hues.
    categories: {
      PuzzleCategory.memory: Color(0xFF0369A1),
      PuzzleCategory.numberLogic: Color(0xFF6D28D9),
      PuzzleCategory.oddOneOut: Color(0xFFBE185D),
      PuzzleCategory.logic: Color(0xFF047857),
      PuzzleCategory.reaction: Color(0xFFB45309),
    },
  );

  Color category(PuzzleCategory c) => categories[c]!;

  @override
  BrainColors copyWith() => this;

  @override
  BrainColors lerp(ThemeExtension<BrainColors>? other, double t) =>
      t < 0.5 || other is! BrainColors ? this : other;
}

extension BrainColorsContext on BuildContext {
  BrainColors get colors => Theme.of(this).extension<BrainColors>()!;
}
