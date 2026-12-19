import 'package:material_ui/material_ui.dart';

import 'brain_colors.dart';

/// Spacing scale (4-pt grid) and corner radii from UI_UX_SPEC §2.
abstract final class Insets {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

abstract final class Radii {
  static const card = 20.0;
  static const button = 16.0;
  static const chip = 12.0;
}

/// Maximum content width; tablets get a centred column (UI_UX_SPEC §6).
const double maxContentWidth = 600;

const _fontFamily = 'Nunito';

ThemeData buildTheme(Brightness brightness) {
  final c = brightness == Brightness.dark ? BrainColors.dark : BrainColors.light;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: c.primary,
    onPrimary: c.onPrimary,
    secondary: c.accent,
    onSecondary: c.onAccent,
    error: c.error,
    onError: brightness == Brightness.dark ? c.bg : Colors.white,
    surface: c.surface,
    onSurface: c.textHigh,
    onSurfaceVariant: c.textMid,
    surfaceContainerHighest: c.surfaceHigh,
    outline: c.textMid,
  );

  // Type scale: Display 40 · H1 28 · H2 22 · Title 18 · Body 16 · Label 14 · Caption 12.
  final text = TextTheme(
    displaySmall: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: c.textHigh),
    headlineMedium: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: c.textHigh),
    headlineSmall: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: c.textHigh),
    titleMedium: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.textHigh),
    bodyLarge: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.textHigh),
    bodyMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: c.textMid),
    labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: c.textHigh),
    bodySmall: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.textMid),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: _fontFamily,
    scaffoldBackgroundColor: c.bg,
    textTheme: text,
    extensions: [c],
    appBarTheme: AppBarTheme(
      backgroundColor: c.bg,
      foregroundColor: c.textHigh,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.headlineSmall,
    ),
    cardTheme: CardThemeData(
      color: c.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        minimumSize: const Size.fromHeight(56),
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w800,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: c.textHigh,
        minimumSize: const Size.fromHeight(56),
        side: BorderSide(color: c.textMid),
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.button)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: c.textHigh,
        minimumSize: const Size(48, 48),
        textStyle: const TextStyle(
          fontFamily: _fontFamily,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.textMid,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? c.primary : c.surfaceHigh,
      ),
    ),
    dividerTheme: DividerThemeData(color: c.surfaceHigh, thickness: 1),
    dialogTheme: DialogThemeData(
      backgroundColor: c.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(Radii.card)),
    ),
  );
}
