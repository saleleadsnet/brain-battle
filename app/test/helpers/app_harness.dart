import 'package:brain_battle/app/app.dart';
import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fixtures.dart';

final PuzzleBank testBank = loadBundledBank();

/// Everything a widget test needs to run the real app offline: in-memory
/// SQLite, mock shared_preferences and the real bundled bank.
class AppHarness {
  AppHarness._(this.db, this.prefs);

  final AppDatabase db;
  final SharedPreferences prefs;

  static Future<AppHarness> create({bool onboardingSeen = true}) async {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    SharedPreferences.setMockInitialValues({'onboarding.seen': onboardingSeen});
    final prefs = await SharedPreferences.getInstance();
    return AppHarness._(AppDatabase(NativeDatabase.memory()), prefs);
  }

  List<Override> overrides() => [
    sharedPreferencesProvider.overrideWithValue(prefs),
    databaseProvider.overrideWithValue(db),
    puzzleBankProvider.overrideWith((ref) async => testBank),
  ];

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(ProviderScope(overrides: overrides(), child: const BrainBattleApp()));
    await settle(tester);
  }

  /// Unmounts the app (like the OS killing it) without closing the DB.
  Future<void> kill(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// Pumps frames for [d]. Home has a 1 s countdown timer, so pumpAndSettle
/// would never settle; tests advance time explicitly instead.
Future<void> settle(WidgetTester tester, [Duration d = const Duration(milliseconds: 600)]) async {
  const step = Duration(milliseconds: 50);
  var elapsed = Duration.zero;
  while (elapsed < d) {
    await tester.pump(step);
    elapsed += step;
  }
}

/// Runs [body] with the zone clock moved to [instant] while still advancing
/// with the test's fake time, so stopwatches and timers keep working.
T atInstant<T>(DateTime instant, T Function() body) {
  final outer = clock;
  final start = outer.now();
  return withClock(Clock(() => instant.add(outer.now().difference(start))), body);
}
