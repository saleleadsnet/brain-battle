import 'package:flutter/services.dart';

import '../data/settings/settings_repository.dart';

/// Haptic and sound feedback, each switchable in Settings (UI_UX_SPEC §2).
/// Sound uses the platform click, which Android mutes in silent mode.
class FeedbackService {
  const FeedbackService(this._settings);

  final AppSettings _settings;

  Future<void> correct() async {
    if (_settings.haptics) await HapticFeedback.lightImpact();
    if (_settings.sound) await SystemSound.play(SystemSoundType.click);
  }

  Future<void> incorrect() async {
    if (_settings.haptics) await HapticFeedback.mediumImpact();
  }

  /// Non-visual cue for the Reaction target (accessibility, UI_UX_SPEC §5).
  Future<void> cue() async {
    if (_settings.haptics) await HapticFeedback.selectionClick();
    if (_settings.sound) await SystemSound.play(SystemSoundType.click);
  }

  Future<void> tap() async {
    if (_settings.haptics) await HapticFeedback.selectionClick();
  }
}
