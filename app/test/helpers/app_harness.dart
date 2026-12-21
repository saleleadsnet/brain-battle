import 'dart:math';
import 'dart:typed_data';

import 'package:brain_battle/app/app.dart';
import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/features/account/account_controller.dart';
import 'package:brain_battle/features/challenges/challenges_screen.dart';
import 'package:brain_battle/features/practice/practice_screen.dart';
import 'package:brain_battle/features/share/share_sheet.dart';
import 'package:brain_battle/services/backend/backend.dart';
import 'package:brain_battle/services/share_service.dart';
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

/// Stand-in for the rendered card (real encoding is tested separately).
final Uint8List fakePng = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

final PuzzleBank testPracticeBank = loadBundledPracticeBank(testBank);

/// Records share/save calls instead of opening the Android share sheet.
class FakeShareService implements ShareService {
  ShareOutcome shareResult = ShareOutcome.shared;
  SaveOutcome saveResult = SaveOutcome.saved;
  bool canSave = true;
  bool throwOnShare = false;
  final List<({Uint8List png, String text, String fileName})> shared = [];
  final List<String> sharedTexts = [];
  final List<Uint8List> saved = [];

  @override
  Future<ShareOutcome> shareImage(
    Uint8List png, {
    required String text,
    required String fileName,
  }) async {
    if (throwOnShare) throw Exception('share failed');
    shared.add((png: png, text: text, fileName: fileName));
    return shareResult;
  }

  @override
  Future<ShareOutcome> shareText(String text) async {
    sharedTexts.add(text);
    return shareResult;
  }

  @override
  Future<bool> canSaveImage() async => canSave;

  @override
  Future<SaveOutcome> saveImage(Uint8List png, {required String fileName}) async {
    saved.add(png);
    return saveResult;
  }
}

/// Everything a widget test needs to run the real app offline: in-memory
/// SQLite, mock shared_preferences and the real bundled bank.
class AppHarness {
  AppHarness._(this.db, this.prefs);

  final AppDatabase db;
  final SharedPreferences prefs;
  final FakeShareService share = FakeShareService();

  /// The server; null = a build without Firebase, like CI and Phase 2.
  Backend? backend;

  /// Deterministic Practice picks and challenge seeds.
  Random random = Random(7);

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
    practiceBankProvider.overrideWith((ref) async => testPracticeBank),
    shareServiceProvider.overrideWithValue(share),
    cardRendererProvider.overrideWithValue((_) async => fakePng),
    practiceRandomProvider.overrideWithValue(random),
    challengeRandomProvider.overrideWithValue(random),
    if (backend != null) backendProvider.overrideWithValue(backend!),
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
