// On-device end-to-end tests (TEST_PLAN §4, flows 1–3, plus a Phase 2 Practice flow).
//
// Run on a connected Android phone or emulator from app/:
//   flutter test integration_test --flavor dev
//
// The app runs with the real bundled bank and real UI in real time. Storage
// starts empty (in-memory SQLite, fresh preferences) so the tests behave like
// a fresh install and never touch the data of an installed copy.
import 'package:brain_battle/app/app.dart';
import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/data/play_repository.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late SharedPreferences prefs;

  Future<void> launch(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const BrainBattleApp(),
      ),
    );
    await wait(tester, const Duration(seconds: 2));
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
  });
  tearDown(() => db.close());

  testWidgets('fresh install → skip onboarding → full Daily 5 → relaunch shows Done', (
    tester,
  ) async {
    await launch(tester);
    expect(find.text('One Daily 5'), findsOneWidget);
    await tapKey(tester, 'skip');
    await tapKey(tester, 'play');

    final container = ProviderScope.containerOf(tester.element(find.byType(BrainBattleApp)));
    final bank = await container.read(puzzleBankProvider.future);
    final puzzles = selectDailyPuzzles(bank, dateKeyFor(DateTime.now()));
    for (final p in puzzles) {
      await playCorrectly(tester, p);
      expect(find.text('Correct'), findsOneWidget, reason: p.id);
      await tapKey(tester, 'next');
    }
    await wait(tester, const Duration(seconds: 2));
    expect(find.text('Results'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);

    // Relaunch with the same storage.
    await tester.pumpWidget(const SizedBox());
    await launch(tester);
    expect(find.textContaining('Done ✓'), findsOneWidget);
  });

  testWidgets('leaving at puzzle 3 and relaunching resumes at puzzle 3', (tester) async {
    await prefs.setBool('onboarding.seen', true);
    await launch(tester);
    await tapKey(tester, 'play');
    final container = ProviderScope.containerOf(tester.element(find.byType(BrainBattleApp)));
    final bank = await container.read(puzzleBankProvider.future);
    final puzzles = selectDailyPuzzles(bank, dateKeyFor(DateTime.now()));
    for (final p in puzzles.take(2)) {
      await playCorrectly(tester, p);
      await tapKey(tester, 'next');
    }
    await tester.pumpWidget(const SizedBox()); // process killed
    await launch(tester);
    expect(find.text('Resume 3/5'), findsOneWidget);
    await tapKey(tester, 'resume');
    expect(find.text('Puzzle 3 of 5'), findsOneWidget);
  });

  testWidgets('Phase 2: Mixed Practice session ends on its summary, Daily untouched', (
    tester,
  ) async {
    await prefs.setBool('onboarding.seen', true);
    await launch(tester);
    await tapKey(tester, 'open-practice');
    await tapKey(tester, 'practice-mixed');
    final play = (await PlayRepository(db).unfinished(PlayKind.practice))!;
    final container = ProviderScope.containerOf(tester.element(find.byType(BrainBattleApp)));
    final bank = await container.read(practiceBankProvider.future);
    for (final id in play.puzzleIds) {
      await playCorrectly(tester, bank.byId(id)!);
      await tapKey(tester, 'next');
    }
    await wait(tester, const Duration(seconds: 2));
    expect(find.text('Practice summary'), findsOneWidget);
    expect(find.text('5/5'), findsOneWidget);
    expect(await ProgressRepository(db).completedScores(), isEmpty);
  });
}

/// Waits in real time while pumping frames.
Future<void> wait(WidgetTester tester, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await tester.pump();
  }
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await wait(tester, const Duration(milliseconds: 400));
}

Future<void> playCorrectly(WidgetTester tester, Puzzle p) async {
  await tapKey(tester, 'start');
  final content = p.content;
  switch (content) {
    case MemoryGridContent():
      await wait(tester, Duration(milliseconds: content.displayMs + 300));
      for (final c in content.targets) {
        await tapKey(tester, 'cell-$c');
      }
      await tapKey(tester, 'submit');
    case MemorySequenceContent():
      await wait(tester, Duration(milliseconds: content.displayMs + 300));
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
    case OddOneOutContent():
      await tapKey(tester, 'tile-${p.accepted.single}');
      await tapKey(tester, 'submit');
    case ReactionContent():
      for (final delay in content.delaysMs) {
        await wait(tester, Duration(milliseconds: delay + 250));
        await tester.tap(find.byKey(const ValueKey('reaction-arena')));
        await wait(tester, const Duration(milliseconds: 750));
      }
    case TextContent():
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
  }
  await wait(tester, const Duration(milliseconds: 500));
}
