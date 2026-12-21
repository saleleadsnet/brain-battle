// The app's own controllers against the real functions, rules and Auth in
// the Firebase emulators. Run it through firebase/functions:
//   firebase emulators:exec --only auth,firestore,functions \
//     --project demo-brain-battle "npm --prefix functions run test:app"
// Not covered: the Firebase plugins themselves, the Google account sheet and
// App Check; those need a phone and a real project (docs/PHASE3_SETUP.md).
// ignore_for_file: invalid_use_of_visible_for_testing_member
import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/features/account/account_controller.dart';
import 'package:brain_battle/features/account/sync_controller.dart';
import 'package:brain_battle/features/leaderboard/leaderboard_controller.dart';
import 'package:brain_battle/features/online/online_play_controller.dart';
import 'package:brain_battle/services/backend/backend.dart';
import 'package:brain_battle/services/backend/online_models.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../test/helpers/fake_backend.dart' show testPool;
import 'emulator_backend.dart';

final _solutions = {for (final p in testPool) p.id: p};

PlayerAnswer rightAnswer(Puzzle asked) {
  final p = _solutions[asked.id]!;
  return switch (p.content) {
    MemoryGridContent(:final targets) => MultiSelectAnswer(targets.toSet()),
    final OddOneOutContent c => TapAnswer(c.computeOddIndex()!),
    // Misses: the test does not sit through the delays.
    final ReactionContent c => ReactionAnswer([for (final _ in c.delaysMs) null]),
    _ => ChoiceAnswer(p.accepted.first),
  };
}

Future<ProviderContainer> phone(String googleSub) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final db = AppDatabase(NativeDatabase.memory());
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      databaseProvider.overrideWithValue(db),
      backendProvider.overrideWithValue(EmulatorBackend(googleSub)),
    ],
  );
  addTearDown(() async {
    c.dispose();
    await db.close();
  });
  return c;
}

/// Plays today's Daily through [OnlinePlayController]; returns the score.
Future<int> playDaily(ProviderContainer c, {int wrong = 0}) async {
  final provider = onlinePlayProvider(null);
  final sub = c.listen(provider, (_, _) {});
  Future<OnlinePlayState> until(OnlinePhase phase) async {
    for (var i = 0; i < 400; i++) {
      final s = c.read(provider);
      if (s.hasError) fail('${s.error}');
      if (s.value?.phase == phase) return s.value!;
      await Future<void>.delayed(const Duration(milliseconds: 25));
    }
    fail('Never reached $phase: ${c.read(provider).value?.phase}');
  }

  final play = c.read(provider.notifier);
  for (var i = 0; i < 5; i++) {
    await until(OnlinePhase.intro);
    play.startPuzzle();
    final puzzle = (await until(OnlinePhase.playing)).puzzle!;
    expect(puzzle.accepted, isEmpty, reason: 'the server never sends the answer');
    if (puzzle.category == PuzzleCategory.reaction) {
      await Future<void>.delayed(const Duration(milliseconds: 2600));
    }
    play.submit(i < wrong ? null : rightAnswer(puzzle));
    final outcome = (await until(OnlinePhase.feedback)).outcomes.last;
    if (puzzle.category != PuzzleCategory.reaction) {
      expect(outcome.score.base, i < wrong ? 0 : 100, reason: '${puzzle.category}');
    }
    play.next();
  }
  await until(OnlinePhase.completed);
  sub.close();
  return (await c.read(progressRepositoryProvider).session(todayKey()))!.totalScore!;
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('play, rank, link Google, sync, challenge a friend, delete', () async {
    final ali = await phone('ali');
    final score = await playDaily(ali);
    final repo = ali.read(progressRepositoryProvider);
    final session = (await repo.session(todayKey()))!;
    expect(session.isVerified, isTrue);
    expect(session.verifiedAt, isNotNull, reason: 'the server confirmed it');
    expect(score, greaterThan(400));

    await ali.read(accountProvider.notifier).updateProfile(displayName: 'Ali 1', avatarId: 'fox');
    final guest = ali.read(accountProvider).value!.user!;
    final sara = await phone('sara');
    final saraScore = await playDaily(sara, wrong: 2);
    expect(saraScore, lessThan(score));

    for (final period in LeaderboardPeriod.values) {
      final board = (await sara.read(leaderboardProvider(period).future))!;
      expect([for (final e in board.entries) e.score], [score, saraScore]);
      expect(board.entries.first.displayName, 'Ali 1');
      expect((board.me.rank, board.me.score), (2, saraScore));
    }

    // Guest -> Google keeps the player, and the history goes up.
    final account = ali.read(accountProvider.notifier);
    await account.signInWithGoogle();
    expect(ali.read(accountProvider).value!.user!.uid, guest.uid);
    expect(await ali.read(syncProvider.notifier).sync(), isTrue);

    // The same Google account on another phone brings it all back.
    final second = await phone('ali');
    await second.read(accountProvider.notifier).signInWithGoogle();
    expect(await second.read(syncProvider.notifier).sync(), isTrue);
    expect(await second.read(progressRepositoryProvider).completedScores(), {todayKey(): score});
    // One Daily per day, on every phone.
    second.listen(onlinePlayProvider(null), (_, _) {});
    await expectLater(
      second.read(onlinePlayProvider(null).future),
      throwsA(isA<BackendException>().having((e) => e.reason, 'reason', 'started-offline')),
    );

    // Verified friend challenge.
    final made = await account.call('createFriendChallenge', {'dateKey': todayKey()});
    final code = made['code']! as String;
    expect(parseVerifiedCode('Beat me! ${displayVerifiedCode(code)}'), code);
    Future<FriendChallenge> seenBy(ProviderContainer c) async => FriendChallenge.fromJson(
      await c.read(accountProvider.notifier).call('getFriendChallenge', {'code': code}),
    );
    final forSara = await seenBy(sara);
    expect(forSara.next, FriendNext.done);
    expect((forSara.creatorName, forSara.creatorScore), ('Ali 1', score));
    expect(forSara.myScore, saraScore);
    expect((await seenBy(ali)).next, FriendNext.own);
    final omar = await phone('omar');
    await omar.read(accountProvider.notifier).connect();
    expect((await seenBy(omar)).next, FriendNext.daily);

    // A guest whose Google account already exists has to choose.
    final tablet = await phone('ali');
    await tablet.read(accountProvider.notifier).connect();
    await expectLater(
      tablet.read(accountProvider.notifier).signInWithGoogle(),
      throwsA(isA<BackendException>().having((e) => e.reason, 'reason', 'google-in-use')),
    );
    await tablet.read(accountProvider.notifier).switchToGoogle();
    expect(tablet.read(accountProvider).value!.user!.uid, guest.uid);

    await account.deleteAccount();
    sara.invalidate(leaderboardProvider);
    final left = (await sara.read(leaderboardProvider(LeaderboardPeriod.daily).future))!;
    expect([for (final e in left.entries) e.score], [saraScore]);
    // The other phones notice and sign out; their progress stays.
    await expectLater(
      second.read(accountProvider.notifier).updateProfile(),
      throwsA(isA<BackendException>().having((e) => e.reason, 'reason', 'account-deleted')),
    );
    expect(second.read(accountProvider).value!.user, isNull);
    expect(await second.read(progressRepositoryProvider).completedScores(), {todayKey(): score});
  }, timeout: const Timeout(Duration(minutes: 3)));
}
