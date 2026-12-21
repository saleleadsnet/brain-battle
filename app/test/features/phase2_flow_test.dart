import 'package:brain_battle/data/challenge_repository.dart';
import 'package:brain_battle/data/play_repository.dart';
import 'package:brain_battle/domain/achievements.dart';
import 'package:brain_battle/domain/challenge_code.dart';
import 'package:brain_battle/domain/challenge_selection.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/scoring.dart';
import 'package:brain_battle/features/achievements/achievement_notifier.dart';
import 'package:brain_battle/features/daily/daily_controller.dart';
import 'package:brain_battle/features/play/play_controller.dart';
import 'package:brain_battle/data/achievement_repository.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/services/share_service.dart';
import 'package:brain_battle/app/routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show AppBar, Scaffold;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/play.dart';

final day = DateTime.utc(2027, 1, 7, 10);

Future<StoredPlay> currentPlay(AppHarness h, PlayKind kind) async =>
    (await PlayRepository(h.db).unfinished(kind))!;

List<Puzzle> puzzlesOf(StoredPlay p) => [for (final id in p.puzzleIds) testPracticeBank.byId(id)!];

Future<void> openFromHome(WidgetTester tester, String key) async {
  if (find.byKey(ValueKey(key)).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.byKey(ValueKey(key)),
      200,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tapKey(tester, key);
  await settle(tester);
}

/// Records clipboard writes (the platform channel has no handler in tests).
List<String> mockClipboard(WidgetTester tester) {
  final written = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (
    call,
  ) async {
    if (call.method == 'Clipboard.setData') {
      written.add((call.arguments as Map)['text'] as String);
    }
    return null;
  });
  addTearDown(
    () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      null,
    ),
  );
  return written;
}

void main() {
  testWidgets('Practice: a category session runs, saves stats and leaves the Daily alone', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      expect(find.textContaining('Practice XP today: 0/100'), findsOneWidget);
      await tapKey(tester, 'practice-logic');
      await settle(tester);

      final play = await currentPlay(h, PlayKind.practice);
      final puzzles = puzzlesOf(play);
      expect(puzzles.every((p) => p.category == PuzzleCategory.logic), isTrue);
      expect(puzzles.every((p) => p.pool == PuzzlePool.practice), isTrue);
      for (final p in puzzles) {
        await playPuzzle(tester, p);
        expect(find.text('Correct'), findsOneWidget, reason: p.id);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('Practice summary'), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);
      expect(find.text('Practice XP today: 25/100'), findsOneWidget);

      // Daily untouched: no Daily session, streak still 0.
      expect(await ProgressRepository(h.db).completedScores(), isEmpty);
      await h.kill(tester);
      await h.pump(tester);
      expect(find.text('0 days'), findsOneWidget);
      expect(find.text('Today\'s Daily 5'), findsOneWidget);
    });
  });

  testWidgets('Practice: hint removes a wrong option and the speed bonus; one retry', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'practice-logic');
      await settle(tester);
      final p = puzzlesOf(await currentPlay(h, PlayKind.practice)).first;

      // Hint, then answer right fast: base only (100).
      await tapKey(tester, 'start');
      await settle(tester);
      await tapKey(tester, 'hint');
      await settle(tester);
      expect(find.byKey(const ValueKey('hint-banner')), findsOneWidget);
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
      await settle(tester);
      expect(find.text('+100'), findsOneWidget);
      expect(find.text('Hint used: no speed bonus.'), findsOneWidget);
      await tapKey(tester, 'next');
      await settle(tester);

      // Wrong, then retry right: answer hidden until asked, retry has no speed bonus.
      final p2 = puzzlesOf(await currentPlay(h, PlayKind.practice))[1];
      await playPuzzle(tester, p2, correct: false);
      expect(find.byKey(const ValueKey('retry')), findsOneWidget);
      expect(find.byKey(const ValueKey('show-answer')), findsOneWidget);
      await tapKey(tester, 'retry');
      await settle(tester);
      await playPuzzle(tester, p2);
      expect(find.text('+100'), findsOneWidget);
      expect(find.byKey(const ValueKey('retry')), findsNothing);

      final stored = await PlayRepository(h.db).play((await currentPlay(h, PlayKind.practice)).id);
      expect(stored!.results[0].hintUsed, isTrue);
      expect(stored.results[1].retried, isTrue);
      expect(stored.results[1].firstTryCorrect, isFalse);
    });
  });

  testWidgets('Practice: leaving mid-session and coming back resumes it', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'practice-mixed');
      await settle(tester);
      final play = await currentPlay(h, PlayKind.practice);
      final puzzles = puzzlesOf(play);
      expect(puzzles.map((p) => p.category).toSet(), PuzzleCategory.values.toSet());
      await playPuzzle(tester, puzzles[0]);
      await tapKey(tester, 'next');
      await settle(tester);

      await h.kill(tester);
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'resume-practice');
      await settle(tester);
      expect((await currentPlay(h, PlayKind.practice)).id, play.id);
      expect(find.textContaining('puzzle 2 of 5'), findsOneWidget);
    });
  });

  testWidgets('Practice: a hint still removes the speed bonus after leaving', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'practice-logic');
      await settle(tester);
      final p = puzzlesOf(await currentPlay(h, PlayKind.practice)).first;
      await tapKey(tester, 'start');
      await settle(tester);
      await tapKey(tester, 'hint');
      await settle(tester);

      await h.kill(tester);
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'resume-practice');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester);
      expect(find.byKey(const ValueKey('hint-banner')), findsOneWidget);
      expect(find.byKey(const ValueKey('hint')), findsNothing);
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
      await settle(tester);
      expect(find.text('+100'), findsOneWidget);
      expect(find.text('Hint used: no speed bonus.'), findsOneWidget);
    });
  });

  testWidgets('Practice: a perfect retry keeps the points of a fast partial answer', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      final p = testPracticeBank.puzzles.firstWhere(
        (p) => p.content is MemoryGridContent && p.difficulty == 3,
      );
      final targets = (p.content as MemoryGridContent).targets;
      final play = await PlayRepository(h.db).start(
        kind: PlayKind.practice,
        category: PuzzleCategory.memory,
        bankVersion: testPracticeBank.bankVersion,
        puzzleIds: [p.id],
        nowUtc: day,
      );
      await h.pump(tester);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(Routes.play(play.id));
      await settle(tester);

      // Five of the six stars, fast: 83 + 83.
      await tapKey(tester, 'start');
      await settle(tester, const Duration(seconds: 4));
      for (final c in targets.skip(1)) {
        await tapKey(tester, 'cell-$c');
      }
      await tapKey(tester, 'submit');
      await settle(tester);
      expect(find.text('+166'), findsOneWidget);

      await tapKey(tester, 'retry');
      await settle(tester);
      await playPuzzle(tester, p);
      expect(find.text('Correct'), findsOneWidget);
      expect(find.text('+166'), findsOneWidget);
      expect(find.text('Your first try scored higher, so its points count.'), findsOneWidget);
      final stored = (await PlayRepository(h.db).play(play.id))!;
      expect((stored.totalScore, stored.results.single.outcome.isFullyCorrect), (166, true));
    });
  });

  testWidgets('system Back on Practice and Challenges goes Home, even alone on the stack', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      for (final (route, title) in [
        (Routes.practice, 'Practice'),
        (Routes.challenges, 'Challenge a friend'),
      ]) {
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(route);
        await settle(tester);
        expect(find.widgetWithText(AppBar, title), findsOneWidget);
        await tester.binding.handlePopRoute();
        await settle(tester);
        expect(find.widgetWithText(AppBar, title), findsNothing);
        expect(find.text('Today\'s Daily 5'), findsOneWidget);
      }
    });
  });

  testWidgets('Achievement banners go away on their own', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      final challenges = ChallengeRepository(h.db, PlayRepository(h.db));
      final code = ChallengeCode(bankMajor: 1, seed: 5);
      await challenges.save(code: code, role: ChallengeRole.created, nowUtc: day);
      await challenges.markShared(code, day);
      final container = ProviderScope.containerOf(tester.element(find.byType(Scaffold).first));
      await container.read(achievementNotifierProvider.notifier).check();
      await settle(tester);
      expect(find.text('Achievement unlocked: Challenger'), findsOneWidget);
      await settle(tester, const Duration(seconds: 6));
      expect(find.text('Achievement unlocked: Challenger'), findsNothing);
    });
  });

  testWidgets('Challenge: a double tap on Create makes one challenge', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-challenges');
      final create = find.byKey(const ValueKey('create-challenge'));
      await tester.tap(create);
      await tester.tap(create);
      await settle(tester);
      expect(find.textContaining('puzzle 1 of 5'), findsOneWidget);
      final repo = ChallengeRepository(h.db, PlayRepository(h.db));
      expect(await repo.history(), hasLength(1));
    });
  });

  testWidgets('Challenge: own message is ignored; a second friend\'s score is a choice', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      final plays = PlayRepository(h.db);
      final challenges = ChallengeRepository(h.db, plays);
      final code = ChallengeCode(bankMajor: 1, seed: 31337);
      final p = selectChallengePuzzles(testPracticeBank, code).first;
      await challenges.save(code: code, role: ChallengeRole.created, nowUtc: day);
      final play = await plays.start(
        kind: PlayKind.challenge,
        challengeCode: code.canonical,
        bankVersion: testPracticeBank.bankVersion,
        puzzleIds: [p.id],
        nowUtc: day,
      );
      await challenges.attachPlay(code, play.id);
      await plays.recordOutcome(
        id: play.id,
        position: 0,
        outcome: PuzzleOutcome(
          puzzleId: p.id,
          category: p.category,
          cNum: 1,
          cDen: 1,
          timeMs: 1000,
          timedOut: false,
          score: const PuzzleScore(base: 100, speed: 80),
        ),
        answer: null,
        hintUsed: false,
        nowUtc: day,
      );
      Future<int?> claimed() async => (await challenges.challenge(code))!.claimedScore;
      Future<void> enter(String message) async {
        GoRouter.of(tester.element(find.byType(Scaffold).first)).go(Routes.challenges);
        await settle(tester);
        await tester.enterText(find.byKey(const ValueKey('code-field')), message);
        await tapKey(tester, 'enter-code');
        await settle(tester);
      }

      await h.pump(tester);
      await enter(challengeShareText(code, 180));
      expect(find.text('That is your own message, so no score was added.'), findsOneWidget);
      expect(await claimed(), isNull);

      await enter(challengeReplyText(code, 180)); // a real tie still counts
      expect(await claimed(), 180);

      await enter(challengeReplyText(code, 950));
      expect(find.text('Use the new score?'), findsOneWidget);
      await tapKey(tester, 'keep-score');
      await settle(tester);
      expect(await claimed(), 180);

      await enter(challengeReplyText(code, 950));
      await tapKey(tester, 'replace-score');
      await settle(tester);
      expect(await claimed(), 950);
      expect(find.text('950'), findsOneWidget);
      expect(find.text('Your friend scored higher'), findsOneWidget);
      await settle(tester, const Duration(seconds: 20)); // let the messages finish
    });
  });

  testWidgets('Challenge: create, play, see the code; the same code gives the same puzzles', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-challenges');
      await tapKey(tester, 'create-challenge');
      await settle(tester);
      final play = await currentPlay(h, PlayKind.challenge);
      final code = ChallengeCode.parse(play.challengeCode!);
      final puzzles = puzzlesOf(play);
      expect(
        puzzles.map((p) => p.id),
        selectChallengePuzzles(testPracticeBank, code).map((p) => p.id),
      );
      expect(find.byKey(const ValueKey('hint')), findsNothing); // no hints in challenges
      for (final p in puzzles) {
        await playPuzzle(tester, p);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      expect(find.text(code.display), findsOneWidget);
      expect(find.text('No score shared'), findsOneWidget);

      // Copying the message counts as sending: Challenger unlocks once.
      final clipboard = mockClipboard(tester);
      await scrollAndTapKey(tester, 'copy-challenge');
      await settle(tester);
      expect(clipboard.single, challengeShareText(code, 990));
      expect(find.text('Challenge message copied'), findsOneWidget);
      await settle(tester, const Duration(seconds: 5));
      expect(find.text('Achievement unlocked: Challenger'), findsOneWidget);
      final unlocked = await AchievementRepository(h.db).unlocked();
      expect(unlocked.keys, contains(Achievement.challenger));
      // No practice XP from challenge plays.
      expect(await PlayRepository(h.db).practiceXp(), 0);
    });
  });

  testWidgets('Challenge: enter a friend\'s message; their score is shown as unverified', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    final code = ChallengeCode(bankMajor: 1, seed: 31337);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-challenges');

      // Bad input first: clear error, nothing saved.
      await tester.enterText(find.byKey(const ValueKey('code-field')), 'BB-1234');
      await tapKey(tester, 'enter-code');
      await settle(tester);
      expect(find.text(ChallengeCodeError.wrongLength.message), findsOneWidget);

      // A code from a newer bank asks for an update.
      final newer = ChallengeCode(bankMajor: 2, seed: 1);
      await tester.enterText(find.byKey(const ValueKey('code-field')), newer.display);
      await tapKey(tester, 'enter-code');
      await settle(tester);
      expect(
        find.text('This challenge uses newer puzzles. Update Brain Battle to play it.'),
        findsOneWidget,
      );
      expect(await ChallengeRepository(h.db, PlayRepository(h.db)).history(), isEmpty);

      await tester.enterText(
        find.byKey(const ValueKey('code-field')),
        challengeShareText(code, 640),
      );
      await tapKey(tester, 'enter-code');
      await settle(tester);
      expect(find.text(code.display), findsOneWidget);
      expect(find.text('640'), findsOneWidget);
      expect(find.text('Unverified'), findsOneWidget);

      await tapKey(tester, 'play-challenge');
      await settle(tester);
      final puzzles = puzzlesOf(await currentPlay(h, PlayKind.challenge));
      for (final p in puzzles) {
        await playPuzzle(tester, p);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      expect(find.text('You scored higher'), findsOneWidget);
      expect(find.text('Achievement unlocked: Rival'), findsOneWidget);

      // The history list labels the friend's score too.
      await tester.binding.handlePopRoute();
      await settle(tester);
      await tester.scrollUntilVisible(
        find.textContaining('vs 640 (unverified)'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('vs 640 (unverified)'), findsOneWidget);
    });
  });

  testWidgets('Share: success, cancel and failure are each handled', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'practice-memory');
      await settle(tester);
      for (final p in puzzlesOf(await currentPlay(h, PlayKind.practice))) {
        await playPuzzle(tester, p);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await settle(tester, const Duration(seconds: 1));
      await scrollAndTapKey(tester, 'share');
      await settle(tester);
      expect(find.text('Share result'), findsOneWidget);

      Future<void> shareOnce() async {
        await tapKey(tester, 'share-image');
        await settle(tester);
      }

      await shareOnce();
      expect(h.share.shared, hasLength(1));
      final png = h.share.shared.single.png;
      expect(png, fakePng);
      expect(h.share.shared.single.text, contains('Memory practice'));

      h.share.shareResult = ShareOutcome.dismissed;
      await shareOnce();
      expect(find.text('Sharing cancelled.'), findsOneWidget);

      h.share.shareResult = ShareOutcome.failed;
      await shareOnce();
      expect(find.text('Couldn\'t open sharing. Please try again.'), findsOneWidget);

      h.share.throwOnShare = true;
      await shareOnce();
      expect(find.text('Couldn\'t create the image. Please try again.'), findsOneWidget);

      // Save to Pictures where supported.
      await tapKey(tester, 'save-image');
      await settle(tester);
      expect(h.share.saved, hasLength(1));
      expect(find.text('Saved to Pictures/Brain Battle.'), findsOneWidget);
      // Let the snack bars finish before the app is torn down.
      await settle(tester, const Duration(seconds: 6));
    });
  });

  testWidgets('Achievements and Profile show real progress', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await openFromHome(tester, 'open-achievements');
      expect(find.text('0 of 16 unlocked'), findsOneWidget);
      expect(find.text('First Daily'), findsOneWidget);
      await h.kill(tester);
      await h.pump(tester);
      await openFromHome(tester, 'open-profile');
      expect(find.text('Level 0'), findsOneWidget);
      expect(find.text('Streak freezes: 0 of 2'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('No practice yet.'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('No practice yet.'), findsOneWidget);
    });
  });

  testWidgets('the app going to the background pauses Daily and Practice puzzles', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tapKey(tester, 'play');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await settle(tester);
      expect(find.text('Paused'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
      await tapKey(tester, 'resume');
      await settle(tester);
      expect(find.text('Paused'), findsNothing);

      await h.kill(tester);
      await h.pump(tester);
      await openFromHome(tester, 'open-practice');
      await tapKey(tester, 'practice-number_logic');
      await settle(tester);
      await tapKey(tester, 'start');
      await settle(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await settle(tester);
      expect(find.text('Paused'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await settle(tester);
    });
  });

  testWidgets(
    'leaving the app while an answer is being saved gives the next puzzle a fresh timer',
    (tester) async {
      usePhoneSize(tester);
      final h = await AppHarness.create();
      addTearDown(h.db.close);
      ProviderContainer container() =>
          ProviderScope.containerOf(tester.element(find.byType(Scaffold).last), listen: false);
      await atInstant(day, () async {
        await h.pump(tester);
        await openFromHome(tester, 'open-practice');
        await tapKey(tester, 'practice-number_logic');
        await settle(tester);
        final id = (await currentPlay(h, PlayKind.practice)).id;
        await tapKey(tester, 'start');
        await settle(tester, const Duration(seconds: 3));
        final practice = container().read(playControllerProvider(id).notifier);
        // Android sends "inactive" before the answer has reached the database.
        final saving = practice.submit(null);
        practice.pause();
        await settle(tester);
        await saving;
        final play = await currentPlay(h, PlayKind.practice);
        expect((play.currentIndex, play.currentElapsedMs), (1, 0));

        await h.kill(tester);
        await h.pump(tester);
        await tapKey(tester, 'play');
        await settle(tester);
        await tapKey(tester, 'start');
        await settle(tester, const Duration(seconds: 3));
        final daily = container().read(dailyControllerProvider.notifier);
        final savingDaily = daily.submit(null);
        daily.pause();
        await settle(tester);
        await savingDaily;
        final session = (await ProgressRepository(h.db).session('2027-01-07'))!;
        expect((session.currentIndex, session.currentElapsedMs), (1, 0));
      });
    },
  );

  for (final (label, size) in [
    ('small 360×640', const Size(360, 640)),
    ('large 480×1000', const Size(480, 1000)),
  ]) {
    testWidgets('Phase 2 screens have no overflow at 2.0 text scale on $label', (tester) async {
      usePhoneSize(tester, size: size, textScale: 2.0);
      final h = await AppHarness.create();
      addTearDown(h.db.close);
      Future<void> scrollThrough() async {
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, -400));
          await tester.pump(const Duration(milliseconds: 50));
        }
        for (var i = 0; i < 12; i++) {
          await tester.drag(find.byType(ListView).last, const Offset(0, 400));
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      await atInstant(day, () async {
        await h.pump(tester);
        await scrollThrough();
        await openFromHome(tester, 'open-practice');
        await scrollThrough();
        await scrollAndTapKey(tester, 'practice-mixed');
        await settle(tester);
        final puzzles = puzzlesOf(await currentPlay(h, PlayKind.practice));
        for (final p in puzzles) {
          await playPuzzle(tester, p, correct: p.category != PuzzleCategory.logic);
          if (find.byKey(const ValueKey('show-answer')).evaluate().isNotEmpty) {
            await tapKey(tester, 'show-answer');
            await settle(tester);
          }
          await tapKey(tester, 'next');
          await settle(tester);
        }
        await settle(tester, const Duration(seconds: 1));
        expect(find.text('Practice summary'), findsOneWidget);
        await scrollThrough();
        await scrollAndTapKey(tester, 'share');
        await settle(tester);
        await scrollThrough();

        await h.kill(tester);
        await h.pump(tester);
        await openFromHome(tester, 'open-challenges');
        await scrollThrough();
        await h.kill(tester);
        await h.pump(tester);
        await openFromHome(tester, 'open-profile');
        await scrollThrough();
        await h.kill(tester);
        await h.pump(tester);
        await openFromHome(tester, 'open-achievements');
        await scrollThrough();
        // Any RenderFlex overflow above fails the test.
      });
    });
  }

  testWidgets('A replaced (abandoned) practice session shows a clear message, not a summary', (
    tester,
  ) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      final plays = PlayRepository(h.db);
      final ids = [for (final p in testPracticeBank.puzzles.take(5)) p.id];
      final old = await plays.start(
        kind: PlayKind.practice,
        category: PuzzleCategory.logic,
        bankVersion: testPracticeBank.bankVersion,
        puzzleIds: ids,
        nowUtc: day,
      );
      await plays.start(
        kind: PlayKind.practice,
        category: PuzzleCategory.logic,
        bankVersion: testPracticeBank.bankVersion,
        puzzleIds: ids,
        nowUtc: day,
      );
      expect((await plays.play(old.id))!.status, PlayStatus.abandoned);
      await h.pump(tester);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(Routes.play(old.id));
      await settle(tester);
      expect(find.text('This session was replaced by a newer one.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
