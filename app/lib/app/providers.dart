import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/date_keys.dart';
import '../data/bank/puzzle_bank_loader.dart';
import '../data/db/app_database.dart';
import '../data/achievement_repository.dart';
import '../data/challenge_repository.dart';
import '../data/play_repository.dart';
import '../data/progress_repository.dart';
import '../data/settings/settings_repository.dart';
import '../data/verified_challenge_repository.dart';
import '../domain/models/puzzle.dart';
import '../services/feedback_service.dart';

/// Provided in `main()` once SharedPreferences has loaded.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPreferencesProvider must be overridden'),
);

/// The on-device database. Tests override it with an in-memory database.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase.open();
  ref.onDispose(db.close);
  return db;
});

final progressRepositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(ref.watch(databaseProvider)),
);

/// The bundled puzzle bank, loaded and validated once.
final puzzleBankProvider = FutureProvider<PuzzleBank>(
  (ref) => PuzzleBankLoader(rootBundle).load(),
  // An invalid bundled bank will not fix itself; show the error instead.
  retry: (_, _) => null,
);

/// The bundled Practice bank (Phase 2), validated against the Daily bank so
/// Practice and challenges can never show a Daily puzzle.
final practiceBankProvider = FutureProvider<PuzzleBank>(
  (ref) async =>
      PuzzleBankLoader(rootBundle).loadPractice(await ref.watch(puzzleBankProvider.future)),
  retry: (_, _) => null,
);

final playRepositoryProvider = Provider<PlayRepository>(
  (ref) => PlayRepository(ref.watch(databaseProvider)),
);

final challengeRepositoryProvider = Provider<ChallengeRepository>(
  (ref) => ChallengeRepository(ref.watch(databaseProvider), ref.watch(playRepositoryProvider)),
);

final verifiedChallengeRepositoryProvider = Provider<VerifiedChallengeRepository>(
  (ref) => VerifiedChallengeRepository(ref.watch(databaseProvider)),
);

final achievementRepositoryProvider = Provider<AchievementRepository>(
  (ref) => AchievementRepository(ref.watch(databaseProvider)),
);

/// Current UTC day key, read from the zone clock (fakeable in tests).
String todayKey() => dateKeyFor(clock.now());

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(sharedPreferencesProvider)),
);

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() => ref.watch(settingsRepositoryProvider).load();

  Future<void> update(AppSettings Function(AppSettings) change) async {
    state = change(state);
    await ref.read(settingsRepositoryProvider).save(state);
  }
}

final settingsProvider = NotifierProvider<SettingsController, AppSettings>(SettingsController.new);

final feedbackServiceProvider = Provider<FeedbackService>(
  (ref) => FeedbackService(ref.watch(settingsProvider)),
);
