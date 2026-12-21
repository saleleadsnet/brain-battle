import 'package:brain_battle/app/routes.dart';
import 'package:brain_battle/app/router.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/features/challenges/verified_challenge_screen.dart';
import 'package:brain_battle/services/backend/backend.dart';
import 'package:brain_battle/services/backend/online_models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/app_harness.dart';
import '../helpers/play.dart';
import 'online_daily_test.dart' show bannersGone, day, key, onlineTest, playAll;

LeaderboardEntry player(int i) => LeaderboardEntry(
  uid: 'p$i',
  displayName: 'Player $i',
  avatarId: 'fox',
  score: 1000 - i,
  totalTimeMs: 40000 + i,
);

void go(WidgetTester tester, String route) =>
    ProviderScope.containerOf(tester.element(find.byType(Navigator).first))
        .read(routerProvider)
        .go(route);

Future<void> open(WidgetTester tester, String route) async {
  go(tester, route);
  await settle(tester);
}

void main() {
  group('Leaderboard', () {
    onlineTest('signed out → guest → empty board', (tester, h, server) async {
      await scrollAndTapKey(tester, 'open-leaderboard');
      await settle(tester);
      expect(find.text('Join the leaderboard'), findsOneWidget);
      expect(server.calls, isEmpty);
      await tapKey(tester, 'join-leaderboard');
      await settle(tester);
      expect(find.text('Be the first today'), findsOneWidget);
    });

    onlineTest('order, pages of 50, at most 100, own rank pinned, cached for a minute', (
      tester,
      h,
      server,
    ) async {
      server.others = [for (var i = 1; i <= 130; i++) player(i)];
      await tapKey(tester, 'play');
      await settle(tester);
      // One right answer: far below the 130 others.
      await playPuzzle(tester, server.puzzles.first);
      await tapKey(tester, 'next');
      await settle(tester);
      for (var i = 1; i < 5; i++) {
        await playPuzzle(tester, server.puzzles[i], correct: false);
        await tapKey(tester, 'next');
        await settle(tester);
      }
      await scrollAndTapKey(tester, 'see-leaderboard');
      await settle(tester);
      expect(find.text('Player 1'), findsOneWidget);
      expect(find.text('Your rank: #131'), findsOneWidget);
      expect(server.pages.single, (board: 'daily_$key', limit: 50, after: null));

      final list = find.descendant(
        of: find.byKey(const ValueKey('board-daily')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('load-more')),
        600,
        scrollable: list,
      );
      expect(find.text('Player 50'), findsOneWidget);
      // A failed page can be tried again and loses nothing.
      server.failWith['leaderboard'] = ['offline'];
      await tapKey(tester, 'load-more');
      await settle(tester);
      expect(find.textContaining('Couldn\'t load'), findsOneWidget);
      await tapKey(tester, 'load-more');
      await settle(tester);
      await tester.scrollUntilVisible(find.text('Player 100'), 600, scrollable: list);
      await tester.drag(list, const Offset(0, -2000));
      await settle(tester);
      expect(find.byKey(const ValueKey('load-more')), findsNothing);
      expect(server.pages.map((p) => p.after), [null, 50]);

      // Opening it again within a minute asks for nothing new.
      await open(tester, Routes.home);
      await scrollAndTapKey(tester, 'open-leaderboard');
      await settle(tester);
      expect(server.pages, hasLength(2));
      await open(tester, Routes.home);
      await settle(tester, const Duration(seconds: 61));
      await scrollAndTapKey(tester, 'open-leaderboard');
      await settle(tester);
      expect(server.pages, hasLength(3));

      await tapKey(tester, 'tab-weekly');
      await settle(tester);
      expect(server.pages.last.board, 'weekly_2027-W01');
    });

    onlineTest('offline and errors: a clear message, then a retry works', (
      tester,
      h,
      server,
    ) async {
      await tapKey(tester, 'play');
      await settle(tester);
      await tester.tap(find.byTooltip('Leave'));
      await settle(tester);
      await tapKey(tester, 'confirm');
      await settle(tester);
      server.offline = true;
      await scrollAndTapKey(tester, 'open-leaderboard');
      await settle(tester);
      expect(find.text('Connect to see rankings'), findsOneWidget);
      server.offline = false;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('Be the first today'), findsOneWidget);
    });

    onlineTest('a player without a verified score today sees others, unranked', (
      tester,
      h,
      server,
    ) async {
      server.others = [player(1)];
      await scrollAndTapKey(tester, 'open-leaderboard');
      await settle(tester);
      await tapKey(tester, 'join-leaderboard');
      await settle(tester);
      expect(find.text('You are not ranked yet'), findsOneWidget);
      expect(find.text('Player 1'), findsOneWidget);
    });
  });

  group('Verified challenges', () {
    onlineTest('create from a verified result, share, listed apart from offline ones', (
      tester,
      h,
      server,
    ) async {
      await tapKey(tester, 'play');
      await settle(tester);
      await playAll(tester, server);
      await scrollAndTapKey(tester, 'challenge-friend');
      await settle(tester);
      expect(find.text('BB-G7K4-QX9M'), findsOneWidget);
      expect(find.text('Verified'), findsOneWidget);
      await scrollAndTapKey(tester, 'share-verified');
      await settle(tester);
      expect(h.share.sharedTexts.single, contains('BB-G7K4-QX9M'));
      expect(h.share.sharedTexts.single, contains('checked by the server'));
      await open(tester, Routes.challenges);
      expect(find.text('Verified challenges'), findsOneWidget);
      expect(find.text('Offline challenges (unverified)'), findsOneWidget);
    });

    onlineTest('enter a friend\'s verified code, play their day, compare; Daily untouched', (
      tester,
      h,
      server,
    ) async {
      server.addChallenge('HAAAA111', dateKey: '2027-01-07', score: 100);
      await open(tester, Routes.challenges);
      await tester.enterText(
        find.byKey(const ValueKey('code-field')),
        verifiedShareText('HAAAA111', 100),
      );
      await scrollAndTapKey(tester, 'enter-code');
      await settle(tester);
      expect(find.textContaining('Clever Fox 7'), findsWidgets);
      await scrollAndTapKey(tester, 'play-verified');
      await settle(tester);
      await playAll(tester, server);
      expect(find.text('You scored higher'), findsOneWidget);
      expect(await ProgressRepository(h.db).session(key), isNull);
      expect(server.board, isEmpty);
      await open(tester, Routes.home);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
    });

    onlineTest('a challenge about today leads to today\'s own Daily', (tester, h, server) async {
      server.addChallenge('HAAAA111', dateKey: key);
      await open(tester, Routes.verifiedChallenge('HAAAA111'));
      await scrollAndTapKey(tester, 'play-daily-for-challenge');
      await settle(tester);
      await playAll(tester, server);
      expect(find.text('Verified result · $key'), findsOneWidget);
      await open(tester, Routes.verifiedChallenge('HAAAA111'));
      expect(find.byKey(const ValueKey('my-verified-score')), findsOneWidget);
      expect(find.textContaining('Not played'), findsNothing);
    });

    onlineTest('unknown code and offline are explained', (tester, h, server) async {
      await open(tester, Routes.verifiedChallenge('ZZZZ9999'));
      expect(find.textContaining('No verified challenge has that code'), findsOneWidget);
      server.offline = true;
      await tester.tap(find.text('Try again'));
      await settle(tester);
      expect(find.text('You are offline'), findsOneWidget);
    });

    test('verified codes are recognised in any spelling, offline codes are not', () {
      expect(parseVerifiedCode('bb-g7k4-qx9m'), 'G7K4QX9M');
      expect(parseVerifiedCode('G7K4QXOI'), 'G7K4QX01');
      expect(parseVerifiedCode(verifiedShareText('G7K4QX9M', 5)), 'G7K4QX9M');
      expect(parseVerifiedCode('BB-20AB-CDEF'), isNull); // offline format 2
      expect(parseVerifiedCode('BB-10AB-CDEF'), isNull); // offline format 1
      expect(parseVerifiedCode('hello'), isNull);
      expect(parseVerifiedCode(''), isNull);
    });
  });

  group('Account', () {
    Future<void> settings(WidgetTester tester) => open(tester, Routes.settings);

    onlineTest('guest → Google keeps the player, the verified Daily and all progress', (
      tester,
      h,
      server,
    ) async {
      await tapKey(tester, 'play');
      await settle(tester);
      await playAll(tester, server);
      final before = server.user!.uid;
      await settings(tester);
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      expect(server.user!.uid, before);
      expect(server.user!.isGuest, isFalse);
      expect(server.progress[before]!.keys, [key]);
      expect(server.progress[before]![key]!['verified'], isTrue);
      expect(find.text('Signed in with Google'), findsOneWidget);
      expect(find.text('Swift Owl 42'), findsOneWidget);
    });

    onlineTest('closing the Google sheet changes nothing; no connection is explained', (
      tester,
      h,
      server,
    ) async {
      await settings(tester);
      server.cancelGoogle = true;
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      expect(server.user, isNull);
      expect(find.byKey(const ValueKey('google-sign-in')), findsOneWidget);
      server.offline = true;
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      expect(find.textContaining('No connection to the server'), findsOneWidget);
    });

    onlineTest('Google account with an older game: asks, removes the guest, merges progress', (
      tester,
      h,
      server,
    ) async {
      server.progress['old'] = {
        '2027-01-07': {
          'dateKey': '2027-01-07',
          'score': 800,
          'correct': 5,
          'verified': true,
          'completedAt': DateTime.utc(2027, 1, 7, 9).millisecondsSinceEpoch,
        },
      };
      await tapKey(tester, 'play');
      await settle(tester);
      await playAll(tester, server);
      server.existingGoogleUid = 'old';
      await settings(tester);
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      expect(find.text('Use your existing account?'), findsOneWidget);
      await tapKey(tester, 'confirm');
      await settle(tester);
      expect(server.user!.uid, 'old');
      expect(server.deleted, {'guest1'});
      expect(server.progress['old']!.keys, containsAll(['2027-01-07', key]));
      await open(tester, Routes.home);
      expect(find.text('2 days'), findsOneWidget, reason: 'both days count for the streak');
    });

    onlineTest('sign out keeps progress on the phone', (tester, h, server) async {
      await settings(tester);
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      await bannersGone(tester);
      await open(tester, Routes.home);
      await tapKey(tester, 'play');
      await settle(tester);
      await playAll(tester, server);
      await bannersGone(tester);
      await settings(tester);
      await scrollAndTapKey(tester, 'sign-out');
      await settle(tester);
      await tapKey(tester, 'confirm');
      await settle(tester);
      expect(server.user, isNull);
      await open(tester, Routes.home);
      expect(find.textContaining('Done ✓'), findsOneWidget);
    });

    onlineTest('delete account asks first, removes the server data, keeps the phone\'s', (
      tester,
      h,
      server,
    ) async {
      await tapKey(tester, 'play');
      await settle(tester);
      await playAll(tester, server);
      await settings(tester);
      await scrollAndTapKey(tester, 'delete-account');
      await settle(tester);
      expect(server.deleted, isEmpty);
      await tapKey(tester, 'confirm');
      await settle(tester);
      expect(server.deleted, {'guest1'});
      expect(server.board, isEmpty);
      expect((await ProgressRepository(h.db).completedScores()).keys, [key]);
    });

    onlineTest('change name and avatar; a refused name is explained', (tester, h, server) async {
      await settings(tester);
      await scrollAndTapKey(tester, 'google-sign-in');
      await settle(tester);
      for (final (name, result) in [
        ('bad word', 'Please choose another name.'),
        ('Karachi King', 'Profile saved.'),
      ]) {
        await scrollAndTapKey(tester, 'edit-profile');
        await settle(tester);
        await tester.enterText(find.byKey(const ValueKey('name-field')), name);
        await tapKey(tester, 'avatar-lion');
        await tapKey(tester, 'save-profile');
        await settle(tester);
        expect(find.text(result), findsOneWidget);
        await settle(tester, const Duration(seconds: 5));
      }
      expect(find.text('Karachi King'), findsOneWidget);
    });
  });

  testWidgets('a build without Firebase shows nothing online', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    await atInstant(day, () async {
      await h.pump(tester);
      expect(find.byKey(const ValueKey('open-leaderboard')), findsNothing);
      await open(tester, Routes.settings);
      expect(find.text('Account'), findsNothing);
      await h.kill(tester);
    });
    await h.db.close();
  });
}
