import 'package:shared_preferences/shared_preferences.dart';

/// Theme preference. Dark is the default (UI_UX_SPEC §2).
enum ThemePreference { system, light, dark }

class AppSettings {
  const AppSettings({
    this.theme = ThemePreference.dark,
    this.sound = true,
    this.haptics = true,
    this.reducedMotion = false,
    this.onboardingSeen = false,
  });

  final ThemePreference theme;
  final bool sound;
  final bool haptics;
  final bool reducedMotion;
  final bool onboardingSeen;

  AppSettings copyWith({
    ThemePreference? theme,
    bool? sound,
    bool? haptics,
    bool? reducedMotion,
    bool? onboardingSeen,
  }) => AppSettings(
    theme: theme ?? this.theme,
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    reducedMotion: reducedMotion ?? this.reducedMotion,
    onboardingSeen: onboardingSeen ?? this.onboardingSeen,
  );
}

/// Small settings in shared_preferences (ARCHITECTURE §4).
class SettingsRepository {
  SettingsRepository(this._prefs);

  final SharedPreferences _prefs;

  static const _kTheme = 'settings.theme';
  static const _kSound = 'settings.sound';
  static const _kHaptics = 'settings.haptics';
  static const _kReducedMotion = 'settings.reducedMotion';
  static const _kOnboarding = 'onboarding.seen';

  AppSettings load() {
    const d = AppSettings();
    final themeName = _prefs.getString(_kTheme);
    return AppSettings(
      theme: ThemePreference.values.firstWhere((t) => t.name == themeName, orElse: () => d.theme),
      sound: _prefs.getBool(_kSound) ?? d.sound,
      haptics: _prefs.getBool(_kHaptics) ?? d.haptics,
      reducedMotion: _prefs.getBool(_kReducedMotion) ?? d.reducedMotion,
      onboardingSeen: _prefs.getBool(_kOnboarding) ?? d.onboardingSeen,
    );
  }

  Future<void> save(AppSettings s) async {
    await Future.wait([
      _prefs.setString(_kTheme, s.theme.name),
      _prefs.setBool(_kSound, s.sound),
      _prefs.setBool(_kHaptics, s.haptics),
      _prefs.setBool(_kReducedMotion, s.reducedMotion),
      _prefs.setBool(_kOnboarding, s.onboardingSeen),
    ]);
  }
}
