import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/play.dart';

// Thursday 2027-01-07, 10:00 UTC.
final day = DateTime.utc(2027, 1, 7, 10);
const dayKey = '2027-01-07';

void main() {
  testWidgets('full Daily 5 with correct answers scores 990 and survives restart', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      expect(find.text('Today\'s Daily 5'), findsOneWidget);
      await tapKey(tester, 'play');
      await settle(tester);

      final puzzles = selectDailyPuzzles(testBank, dayKey);
      for (var i = 0; i < 5; i++) {
        expect(find.text('Puzzle ${i + 1} of 5'), findsOneWidget);
        await playPuzzle(tester, puzzles[i]);
        expect(find.text('Correct'), findsOneWidget, reason: puzzles[i].id);
        await tapKey(tester, 'next');
        await settle(tester);
      }

      // 4 timed puzzles answered well under par (200 each) + reaction with
      // a 300 ms median: 100 + floor(100 × 500 / 550) = 190.
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Results'), findsOneWidget);
      expect(totalScore(tester), '990');
      expect(find.text('5/5'), findsOneWidget);
      expect(find.text('Offline result · $dayKey'), findsOneWidget);

      // Kill and relaunch: Home shows today as done.
      await h.kill(tester);
      await h.pump(tester);
      expect(find.text('Done ✓ 990'), findsOneWidget);
      expect(find.text('1 day'), findsOneWidget); // streak
    });
  });

  testWidgets('wrong answers and early reaction taps score 0', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      for (var i = 0; i < 5; i++) {
        await playPuzzle(tester, puzzles[i], correct: false);
        expect(find.text('+0'), findsOneWidget, reason: puzzles[i].id);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('0'), findsWidgets);
      expect(find.text('0/5'), findsOneWidget);
    });
  });

  testWidgets('killing the app mid-Daily resumes at the same puzzle', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      for (var i = 0; i < 2; i++) {
        await playPuzzle(tester, puzzles[i]);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      expect(find.text('Puzzle 3 of 5'), findsOneWidget);

      await h.kill(tester);
      await h.pump(tester);
      expect(find.text('Resume 3/5'), findsOneWidget);
      await tapKey(tester, 'resume');
      await settle(tester);
      expect(find.text('Welcome back! Continuing puzzle 3 of 5.'), findsOneWidget);
      expect(find.text('Puzzle 3 of 5'), findsOneWidget);

      for (var i = 2; i < 5; i++) {
        await playPuzzle(tester, puzzles[i]);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      expect(totalScore(tester), '990');
    });
  });

  testWidgets('pause hides the puzzle and stops the timer; time-up scores 0', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      // Skip to puzzle 2 (Number Logic, timed from the start).
      await playPuzzle(tester, puzzles[0]);
      await tapKey(tester, 'next');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester, const Duration(seconds: 2));
      expect(find.text(puzzles[1].prompt), findsOneWidget);

      await tapKey(tester, 'pause');
      expect(find.text('Paused'), findsOneWidget);
      expect(find.text(puzzles[1].prompt), findsNothing); // hidden while paused
      await settle(tester, const Duration(seconds: 60)); // longer than the limit
      expect(find.text('Paused'), findsOneWidget); // no timeout while paused

      await tapKey(tester, 'resume');
      expect(find.text(puzzles[1].prompt), findsOneWidget);
      // Let the remaining time run out.
      await settle(tester, Duration(milliseconds: puzzles[1].timeLimitMs));
      expect(find.text('Time\'s up'), findsOneWidget);
      expect(find.text('+0'), findsOneWidget);
    });
  });

  testWidgets('feedback shows the correct answer only after submitting', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      await playPuzzle(tester, puzzles[0]);
      await tapKey(tester, 'next');
      await settle(tester);
      final p = puzzles[1];
      await tapKey(tester, 'start');
      expect(find.text('Answer: ${p.accepted.single}'), findsNothing);
      expect(find.text(p.explanation), findsNothing);
      await playPuzzleAnswerOnly(tester, p.options.firstWhere((o) => o != p.accepted.single));
      expect(find.text('Not quite'), findsOneWidget);
      expect(find.text('Answer: ${p.accepted.single}'), findsOneWidget);
      expect(find.text(p.explanation), findsOneWidget);
    });
  });

  testWidgets('a device date earlier than a completed day blocks a new daily', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      for (final p in selectDailyPuzzles(testBank, dayKey)) {
        await playPuzzle(tester, p);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await h.kill(tester);
    });
    await atInstant(day.subtract(const Duration(days: 3)), () async {
      await h.pump(tester);
      expect(find.text('Check your date'), findsOneWidget);
      expect(find.byKey(const ValueKey('play')), findsNothing);
    });
  });

  // Phase 1 final review regressions.

  testWidgets('closing the app on the last feedback screen keeps the Daily 5 completed', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      for (var i = 0; i < 5; i++) {
        await playPuzzle(tester, puzzles[i]);
        if (i < 4) {
          await tapKey(tester, 'next');
          await settle(tester);
        }
      }
      // On the fifth feedback screen; the app is killed before "Next".
      await h.kill(tester);
      await h.pump(tester);
      expect(find.text('Done ✓ 990'), findsOneWidget);
      expect(find.byKey(const ValueKey('resume')), findsNothing);
      final stored = await h.db.select(h.db.puzzleResults).get();
      expect(stored.length, 5);
    });
  });

  testWidgets('a Memory grid resumed after answering began does not show the stars again', (
    tester,
  ) async {
    usePhoneSize(tester);
    // First date from 2027-01-04 whose Memory puzzle is a grid.
    var key = '2027-01-04';
    while (selectDailyPuzzles(testBank, key).first.content is! MemoryGridContent) {
      key = nextDateKey(key);
    }
    final grid = selectDailyPuzzles(testBank, key).first.content as MemoryGridContent;
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(parseDateKey(key).add(const Duration(hours: 10)), () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester, Duration(milliseconds: grid.displayMs + 2600)); // answering > 2 s
      expect(find.textContaining('Memorize'), findsNothing);

      await h.kill(tester);
      await h.pump(tester);
      await tapKey(tester, 'resume');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester, const Duration(milliseconds: 300));
      expect(find.textContaining('Memorize'), findsNothing);
      expect(find.textContaining('Tap the ${grid.targets.length} tiles'), findsOneWidget);
    });
  });

  testWidgets('pausing while the last Reaction result shows still submits on resume', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      final puzzles = selectDailyPuzzles(testBank, dayKey);
      for (var i = 0; i < 4; i++) {
        await playPuzzle(tester, puzzles[i]);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      final reaction = puzzles[4].content as ReactionContent;
      await tapKey(tester, 'start');
      for (var t = 0; t < reaction.trials; t++) {
        await tester.pump(Duration(milliseconds: reaction.delaysMs[t]));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const ValueKey('reaction-arena')));
        await tester.pump(Duration(milliseconds: t < reaction.trials - 1 ? 700 : 100));
      }
      // Last result is on screen (700 ms); pause now.
      await tapKey(tester, 'pause');
      expect(find.text('Paused'), findsOneWidget);
      await settle(tester, const Duration(seconds: 2));
      await tapKey(tester, 'resume');
      await settle(tester, const Duration(milliseconds: 500));
      expect(find.text('Correct'), findsOneWidget);
    });
  });
}

Future<void> playPuzzleAnswerOnly(WidgetTester tester, String option) async {
  await tapKey(tester, 'option-$option');
  await tapKey(tester, 'submit');
  await settle(tester, const Duration(milliseconds: 300));
}

String? totalScore(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const ValueKey('total-score'))).data;
