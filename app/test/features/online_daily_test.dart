import 'package:brain_battle/app/app.dart';
import 'package:brain_battle/data/achievement_repository.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/achievements.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/fake_backend.dart';
import '../helpers/play.dart';

final day = DateTime.utc(2027, 1, 8, 12);
const key = '2027-01-08';

/// Runs [body] with the real app, the fake server and the clock at [day].
void onlineTest(
  String name,
  Future<void> Function(WidgetTester tester, AppHarness h, FakeBackend server) body,
) => testWidgets(name, (tester) async {
  usePhoneSize(tester);
  final h = await AppHarness.create();
  final server = h.backend = FakeBackend();
  await atInstant(day, () async {
    await h.pump(tester);
    await body(tester, h, server);
    await h.kill(tester);
  });
  await h.db.close();
});

Future<void> playAll(WidgetTester tester, FakeBackend server, {int from = 0}) async {
  for (var i = from; i < 5; i++) {
    await playPuzzle(tester, server.puzzles[i]);
    await tapKey(tester, 'next');
    await settle(tester);
  }
}

/// Closes the achievement banners; several queue up over the bottom buttons.
Future<void> bannersGone(WidgetTester tester) async {
  appMessengerKey.currentState!.clearSnackBars();
  await settle(tester);
}

/// Long enough for every automatic retry (1 + 2 + 4 s) to fail.
const allRetries = Duration(seconds: 8);

void main() {
  onlineTest('verified Daily: guest account, server score, ranked, never sends a score', (
    tester,
    h,
    server,
  ) async {
    expect(server.calls, isEmpty, reason: 'nothing goes online before the player does');
    await tapKey(tester, 'play');
    await settle(tester);
    expect(server.user!.isGuest, isTrue);
    expect(find.textContaining('can\'t be paused'), findsOneWidget);

    await playPuzzle(tester, server.puzzles.first);
    expect(find.textContaining('The right answer stays hidden'), findsOneWidget);
    expect(find.text('Test puzzle.'), findsNothing);
    await tapKey(tester, 'next');
    await settle(tester);
    await playAll(tester, server, from: 1);

    expect(find.text('Verified result · $key'), findsOneWidget);
    final s = (await ProgressRepository(h.db).session(key))!;
    expect((s.isVerified, s.isCompleted, s.awaitsVerification), (true, true, false));
    expect(s.totalScore, server.board.single.score);

    // The client only ever sends answers and its own claimed time.
    final sent = server.calls.expand((c) => c.data.keys).toSet();
    expect(sent.intersection({'score', 'base', 'speed', 'cNum', 'total'}), isEmpty);
    expect(server.countOf('startAttempt'), 1);
    expect(server.countOf('submitAnswer'), 5);
    expect(server.countOf('submitAttempt'), 1);
    // Achievements and streak work as after an offline Daily.
    expect(
      await AchievementRepository(h.db).unlocked(),
      containsPair(Achievement.firstDaily, isNotNull),
    );
    await bannersGone(tester);
    await scrollAndTapKey(tester, 'home');
    await settle(tester);
    expect(find.textContaining('Done ✓'), findsOneWidget);
    expect(find.text('1 day'), findsOneWidget);
  });

  onlineTest('no connection at the start: offline play keeps working, unverified and unranked', (
    tester,
    h,
    server,
  ) async {
    server.offline = true;
    await tapKey(tester, 'play');
    await settle(tester);
    expect(find.text('You are offline'), findsOneWidget);
    await tapKey(tester, 'play-offline');
    await settle(tester);
    final offlineSet = selectDailyPuzzles(testBank, key);
    for (final p in offlineSet) {
      await playPuzzle(tester, p);
      await tapKey(tester, 'next');
      await settle(tester);
    }
    expect(find.text('Offline result · $key'), findsOneWidget);
    expect(find.byKey(const ValueKey('challenge-friend')), findsNothing);
    final s = (await ProgressRepository(h.db).session(key))!;
    expect((s.isVerified, s.isCompleted), (false, true));

    // Back online, the same day can't be played again for the leaderboard.
    server.offline = false;
    await scrollAndTapKey(tester, 'home');
    await settle(tester);
    expect(find.byKey(const ValueKey('play')), findsNothing);
    expect(server.attempts, isEmpty);
  });

  onlineTest('a lost reply is repeated: the first answer counts once', (tester, h, server) async {
    await tapKey(tester, 'play');
    await settle(tester);
    server.loseReplyOf.addAll(['markPuzzleStart', 'submitAnswer', 'submitAttempt']);
    await tapKey(tester, 'start');
    await settle(tester, const Duration(milliseconds: 1200));
    // The puzzle opened on the second try; answer it by hand.
    final p = server.puzzles.first;
    await settle(tester, Duration(milliseconds: FakeBackend.displayMs(p) + 200));
    await tapKey(tester, 'cell-0');
    await tapKey(tester, 'submit');
    await settle(tester, const Duration(milliseconds: 1500));
    await tapKey(tester, 'next');
    await settle(tester);
    expect(server.attempts.values.single['outcomes'], hasLength(1));
    await playAll(tester, server, from: 1);
    // The final reply was lost too: the sync right after confirms it.
    await settle(tester);
    expect(find.text('Verified result · $key'), findsOneWidget);
    expect(server.countOf('submitAttempt'), 2);
    final keys = {
      for (final c in server.calls)
        if (c.name == 'submitAttempt') c.data['idempotencyKey'],
    };
    expect(keys, hasLength(1), reason: 'the same key both times');
    expect(server.board, hasLength(1));
  });

  onlineTest('connection drops while answering: the answer is kept and sent on retry', (
    tester,
    h,
    server,
  ) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playPuzzle(tester, server.puzzles.first);
    await tapKey(tester, 'next');
    await settle(tester);
    // Number logic: open it, then lose the connection before submitting.
    await tapKey(tester, 'start');
    await settle(tester);
    server.offline = true;
    final p = server.puzzles[1];
    await tapKey(tester, 'option-${p.accepted.single}');
    await tapKey(tester, 'submit');
    await settle(tester, allRetries);
    expect(find.text('You are offline'), findsOneWidget);
    server.offline = false;
    await tapKey(tester, 'retry');
    await settle(tester);
    expect(find.text('Correct'), findsOneWidget);
    final outcome = (server.attempts.values.single['outcomes']! as List<Map<String, Object?>>).last;
    expect((outcome['cNum'], outcome['timedOut']), (1, false));
    // The server's clock ran during the outage, so the speed bonus shrank.
    expect(outcome['timeMs'], greaterThan(3000));
  });

  onlineTest('connection drops for good: restart the day offline, once', (tester, h, server) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playPuzzle(tester, server.puzzles.first);
    await tapKey(tester, 'next');
    await settle(tester);
    server.offline = true;
    await tapKey(tester, 'start');
    await settle(tester, allRetries);
    await tapKey(tester, 'play-offline');
    await settle(tester);
    expect(find.text('Start again offline?'), findsOneWidget);
    await tapKey(tester, 'confirm');
    await settle(tester);
    expect(find.text('Puzzle 1 of 5'), findsOneWidget);
    final s = (await ProgressRepository(h.db).session(key))!;
    expect((s.isVerified, s.outcomes.length), (false, 0));
  });

  onlineTest('last reply lost and phone goes offline: "Verifying…", confirmed at the next start', (
    tester,
    h,
    server,
  ) async {
    await tapKey(tester, 'play');
    await settle(tester);
    for (var i = 0; i < 4; i++) {
      await playPuzzle(tester, server.puzzles[i]);
      await tapKey(tester, 'next');
      await settle(tester);
    }
    await playPuzzle(tester, server.puzzles[4]);
    server.offline = true;
    await tapKey(tester, 'next');
    await settle(tester);
    expect(find.text('Verifying… · $key'), findsOneWidget);
    await bannersGone(tester);
    await tapKey(tester, 'verify-now');
    await settle(tester);
    expect(find.textContaining('Still no connection'), findsOneWidget);
    expect(server.board, isEmpty);
    await h.kill(tester);

    server.offline = false;
    await h.pump(tester);
    await settle(tester);
    final s = (await ProgressRepository(h.db).session(key))!;
    expect(s.awaitsVerification, isFalse);
    expect(server.board.single.score, s.totalScore);
    await tapKey(tester, 'view-results');
    await settle(tester);
    expect(find.text('Verified result · $key'), findsOneWidget);
  });

  onlineTest('app killed mid-play: resumes at the same puzzle with the clock still running', (
    tester,
    h,
    server,
  ) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playPuzzle(tester, server.puzzles.first);
    await tapKey(tester, 'next');
    await settle(tester);
    await tapKey(tester, 'start');
    await settle(tester, const Duration(seconds: 2));
    await h.kill(tester);
    await tester.pump(const Duration(seconds: 6));

    await h.pump(tester);
    expect(find.text('Resume 2/5'), findsOneWidget);
    await tapKey(tester, 'resume');
    await settle(tester);
    expect(find.textContaining('Its clock is running'), findsOneWidget);
    await tapKey(tester, 'start');
    await settle(tester);
    final p = server.puzzles[1];
    // More than the 8 s so far are gone from the visible timer.
    expect(find.text('${(p.timeLimitMs / 1000).ceil()}s'), findsNothing);
    await tapKey(tester, 'option-${p.accepted.single}');
    await tapKey(tester, 'submit');
    await settle(tester);
    final o = (server.attempts.values.single['outcomes']! as List<Map<String, Object?>>).last;
    expect(o['timeMs'], greaterThan(8000));
  });

  onlineTest('background hides the puzzle but does not stop the clock', (tester, h, server) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playPuzzle(tester, server.puzzles.first);
    await tapKey(tester, 'next');
    await settle(tester);
    await tapKey(tester, 'start');
    await settle(tester);
    final option = find.byKey(ValueKey('option-${server.puzzles[1].accepted.single}'));
    expect(option, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await settle(tester, const Duration(seconds: 5));
    expect(option, findsNothing);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await settle(tester);
    expect(option, findsOneWidget);
    await tester.tap(option);
    await tapKey(tester, 'submit');
    await settle(tester);
    final o = (server.attempts.values.single['outcomes']! as List<Map<String, Object?>>).last;
    expect(o['timeMs'], greaterThan(5000));
  });

  onlineTest('time runs out: the server is told and the puzzle scores 0', (
    tester,
    h,
    server,
  ) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playPuzzle(tester, server.puzzles.first);
    await tapKey(tester, 'next');
    await settle(tester);
    await tapKey(tester, 'start');
    await settle(tester, Duration(milliseconds: server.puzzles[1].timeLimitMs + 800));
    expect(find.text('Time\'s up'), findsOneWidget);
    expect(server.calls.last.data['answer'], isNull);
  });

  onlineTest('an open Memory puzzle never shows its symbols twice', (tester, h, server) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await tapKey(tester, 'start');
    final p = server.puzzles.first;
    await settle(tester, Duration(milliseconds: FakeBackend.displayMs(p) + 500));
    await h.kill(tester);
    await h.pump(tester);
    await tapKey(tester, 'resume');
    await settle(tester);
    await tapKey(tester, 'start');
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.textContaining('Memorize'), findsNothing);
    expect(find.textContaining('tiles that held stars'), findsOneWidget);
  });

  onlineTest('server refusals are explained; the day is playable offline', (
    tester,
    h,
    server,
  ) async {
    for (final (reason, words) in [
      ('no-challenge', 'not ready'),
      ('wrong-day', 'date is different'),
      ('app-check', 'could not confirm this copy'),
      ('rate-limited', 'Too many tries'),
    ]) {
      server.failWith['startAttempt'] = [reason];
      await tapKey(tester, 'play');
      await settle(tester);
      expect(find.textContaining(words), findsOneWidget, reason: reason);
      expect(find.byKey(const ValueKey('play-offline')), findsOneWidget);
      await tester.tap(find.byTooltip('Leave'));
      await settle(tester);
    }
  });

  onlineTest('a Daily finished on another phone of the account is shown, not replayed', (
    tester,
    h,
    server,
  ) async {
    await tapKey(tester, 'play');
    await settle(tester);
    await playAll(tester, server);
    final score = server.board.single.score;
    await h.kill(tester);

    // A second phone, same account, empty database.
    final other = await AppHarness.create();
    other.backend = server;
    await other.pump(tester);
    await tapKey(tester, 'play');
    await settle(tester);
    expect(find.text('Verified result · $key'), findsOneWidget);
    expect((await ProgressRepository(other.db).session(key))!.totalScore, score);
    expect(server.board, hasLength(1));
    await other.kill(tester);
    await other.db.close();
  });

  for (final (name, size) in [
    ('360×640', const Size(360, 640)),
    ('480×1000', const Size(480, 1000)),
  ]) {
    testWidgets('online screens have no overflow at 2.0 text scale on $name', (tester) async {
      usePhoneSize(tester, size: size, textScale: 2);
      final h = await AppHarness.create();
      final server = h.backend = FakeBackend();
      await atInstant(day, () async {
        await h.pump(tester);
        server.offline = true;
        await scrollAndTapKey(tester, 'play');
        await settle(tester);
        server.offline = false;
        await tapKey(tester, 'retry');
        await settle(tester);
        await playAll(tester, server);
        expect(find.text('Verified result · $key'), findsOneWidget);
        await bannersGone(tester);
        await scrollAndTapKey(tester, 'see-leaderboard');
        await settle(tester);
        await tester.tap(find.byTooltip('Back'));
        await settle(tester);
        await scrollAndTapKey(tester, 'challenge-friend');
        await settle(tester);
        expect(find.byKey(const ValueKey('verified-code')), findsOneWidget);
        await h.kill(tester);
      });
      await h.db.close();
    });
  }
}
