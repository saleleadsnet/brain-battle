import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/achievements.dart';
import 'package:brain_battle/features/account/account_controller.dart';
import 'package:brain_battle/features/account/sync_controller.dart';
import 'package:brain_battle/services/backend/backend.dart';
import 'package:brain_battle/services/backend/firebase_backend.dart';
import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/fake_backend.dart';

final now = DateTime.utc(2028, 6, 1, 12);

/// One phone: its own database and settings, talking to a shared server.
class Phone {
  Phone(this.db, this.container);
  final AppDatabase db;
  final ProviderContainer container;

  ProgressRepository get repo => container.read(progressRepositoryProvider);
  AccountController get account => container.read(accountProvider.notifier);
  Future<bool> sync() => container.read(syncProvider.notifier).sync();
  Future<Map<String, int>> scores() => repo.completedScores();

  Future<void> addDay(String key, int score, {String? attemptId, bool confirmed = true}) => db
      .into(db.dailySessions)
      .insert(
        DailySessionsCompanion.insert(
          dateKey: key,
          bankVersion: 'b',
          scoringVersion: 1,
          puzzleIds: '[]',
          status: 'completed',
          startedAt: parseDateKey(key),
          completedAt: Value(parseDateKey(key).add(const Duration(hours: 9))),
          totalScore: Value(score),
          mode: Value(attemptId == null ? 'local' : 'verified'),
          attemptId: Value(attemptId),
          idempotencyKey: Value(attemptId == null ? null : 'k' * 20),
          verifiedAt: Value(attemptId != null && confirmed ? now : null),
        ),
      );
}

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late FakeBackend server;

  Future<Phone> phone([FakeBackend? backend]) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final db = AppDatabase(NativeDatabase.memory());
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        backendProvider.overrideWithValue(backend ?? server),
      ],
    );
    addTearDown(() async {
      c.dispose();
      await db.close();
    });
    return Phone(db, c);
  }

  Future<T> at<T>(Future<T> Function() body) => withClock(Clock.fixed(now), body);

  setUp(() => server = FakeBackend());

  test(
    'never online: sync asks for nothing and needs no connection',
    () => at(() async {
      server.offline = true;
      final p = await phone();
      await p.addDay('2028-05-01', 500);
      expect(await p.sync(), isTrue);
      expect(server.calls, isEmpty);
    }),
  );

  test(
    'guests do not upload history',
    () => at(() async {
      final p = await phone();
      await p.addDay('2028-05-01', 500);
      await p.account.connect();
      expect(await p.sync(), isTrue);
      expect(server.countOf('syncProgress'), 0);
    }),
  );

  test(
    'a long Phase 1/2 history goes up in parts and comes down on a new phone',
    () => at(() async {
      final a = await phone();
      var key = '2027-01-01';
      for (var i = 0; i < 450; i++) {
        await a.addDay(key, 300 + i);
        key = nextDateKey(key);
      }
      await a.account.signInWithGoogle();
      expect(await a.sync(), isTrue);
      expect(
        [
          for (final c in server.calls)
            if (c.name == 'syncProgress') (c.data['days']! as List).length,
        ],
        [400, 50],
      );
      expect(await a.repo.unsyncedDays(), isEmpty);

      final b = await phone();
      await b.account.signInWithGoogle();
      expect(await b.sync(), isTrue);
      expect(await b.scores(), await a.scores());
      // The restored streak and achievements follow from the same history.
      final unlocked = await b.container.read(achievementRepositoryProvider).unlocked();
      expect(unlocked.keys, containsAll([Achievement.firstDaily, Achievement.streak100]));
      // The next sync sends nothing again.
      await b.sync();
      expect(server.calls.last.data['days'], isEmpty);
    }),
  );

  test(
    'interrupted after the first part: the rest follows, nothing is lost or doubled',
    () => at(() async {
      final a = await phone();
      var key = '2027-01-01';
      for (var i = 0; i < 450; i++) {
        await a.addDay(key, 400);
        key = nextDateKey(key);
      }
      await a.account.signInWithGoogle();
      server.loseReplyOf.add('syncProgress');
      expect(await a.sync(), isFalse);
      expect(a.container.read(syncProvider).error!.isOffline, isTrue);
      expect(await a.repo.unsyncedDays(limit: 1000), hasLength(450), reason: 'reply never came');
      expect(await a.sync(), isTrue);
      expect(server.progress.values.single, hasLength(450));
      expect(await a.scores(), hasLength(450));
    }),
  );

  test(
    'two phones with the same day: neither result overwrites the other',
    () => at(() async {
      final a = await phone();
      await a.addDay('2028-05-01', 500);
      await a.account.signInWithGoogle();
      await a.sync();
      final b = await phone();
      await b.addDay('2028-05-01', 900);
      await b.addDay('2028-05-02', 100);
      await b.account.signInWithGoogle();
      await b.sync();
      // An offline phone keeps what its player saw; the account keeps the first.
      expect(await b.scores(), {'2028-05-01': 900, '2028-05-02': 100});
      await a.sync();
      expect(await a.scores(), {'2028-05-01': 500, '2028-05-02': 100});
    }),
  );

  test(
    'a verified result from another phone beats this phone\'s offline one',
    () => at(() async {
      final a = await phone();
      await a.addDay('2028-05-01', 950);
      await a.account.signInWithGoogle();
      server.progress['google1'] = {
        '2028-05-01': {
          'dateKey': '2028-05-01',
          'score': 600,
          'correct': 4,
          'verified': true,
          'completedAt': 0,
        },
      };
      await a.sync();
      expect(await a.scores(), {'2028-05-01': 600});
      expect((await a.repo.session('2028-05-01'))!.totalScore, 950, reason: 'history is kept');
    }),
  );

  test(
    'a day waiting for confirmation is never stored as an offline one',
    () => at(() async {
      final a = await phone();
      await a.account.signInWithGoogle();
      await a.addDay('2028-05-31', 700, attemptId: 'google1_2028-05-31', confirmed: false);
      server.failWith['submitAttempt'] = ['server-error'];
      expect(await a.sync(), isFalse);
      expect(server.countOf('syncProgress'), 0);
      expect((await a.repo.session('2028-05-31'))!.awaitsVerification, isTrue);

      // The server no longer has it: it stays, as an offline result.
      expect(await a.sync(), isTrue);
      final s = (await a.repo.session('2028-05-31'))!;
      expect((s.isVerified, s.totalScore), (false, 700));
      expect(server.progress['google1']!['2028-05-31']!['verified'], isFalse);
    }),
  );

  test(
    'claiming "verified" without an attempt does not make a day verified',
    () => at(() async {
      final a = await phone();
      await a.account.signInWithGoogle();
      await a.addDay('2028-05-31', 1000, attemptId: 'other_2028-05-31');
      await a.sync();
      expect(server.progress['google1']!['2028-05-31']!['verified'], isFalse);
    }),
  );

  test(
    'a day from a clock that was ahead waits instead of blocking the rest',
    () => at(() async {
      final a = await phone();
      await a.addDay('2029-01-01', 700);
      await a.addDay('2028-05-01', 500);
      await a.account.signInWithGoogle();
      expect(await a.sync(), isTrue);
      expect(server.progress['google1']!.keys, ['2028-05-01']);
      expect((await a.repo.unsyncedDays()).single.dateKey, '2029-01-01');
    }),
  );

  test(
    'phone clock ahead of the server: only the days the server kept count as synced',
    () => at(() async {
      final a = await phone();
      server.serverToday = '2028-05-20';
      await a.addDay('2028-06-01', 700);
      await a.addDay('2028-05-01', 500);
      await a.account.signInWithGoogle();
      expect(await a.sync(), isTrue);
      expect((await a.repo.unsyncedDays()).single.dateKey, '2028-06-01');
      server.serverToday = null;
      expect(await a.sync(), isTrue);
      expect(await a.repo.unsyncedDays(), isEmpty);
      expect(server.progress['google1']!.keys, containsAll(['2028-05-01', '2028-06-01']));
    }),
  );

  test(
    'account deleted on another phone: days restored here go to the next account',
    () => at(() async {
      final a = await phone();
      server.progress['google1'] = {
        '2028-04-01': {
          'dateKey': '2028-04-01',
          'score': 800,
          'correct': 5,
          'verified': true,
          'completedAt': 0,
        },
      };
      await a.account.signInWithGoogle();
      await a.sync();
      server.deleted.add('google1');
      expect(await a.sync(), isFalse);
      expect(a.container.read(accountProvider).value!.user, isNull);
      server.existingGoogleUid = 'new';
      await a.account.signInWithGoogle();
      expect(await a.sync(), isTrue);
      expect(await a.scores(), {'2028-04-01': 800});
      expect(server.progress['new']!.keys, ['2028-04-01']);
    }),
  );

  test(
    'another account on the same phone gets this phone\'s days, not the old account\'s',
    () => at(() async {
      final a = await phone();
      await a.addDay('2028-05-01', 500);
      server.progress['google1'] = {
        '2028-04-01': {
          'dateKey': '2028-04-01',
          'score': 800,
          'correct': 5,
          'verified': false,
          'completedAt': 0,
        },
      };
      await a.account.signInWithGoogle();
      await a.sync();
      expect(await a.scores(), hasLength(2));
      await a.account.signOut();
      expect(await a.scores(), hasLength(2), reason: 'signing out removes nothing');
      server.existingGoogleUid = 'sister';
      await a.account.signInWithGoogle();
      await a.sync();
      expect(server.progress['sister']!.keys, ['2028-05-01']);
      expect((await a.scores()).keys, ['2028-05-01']);
    }),
  );

  test(
    'after deleting the account, restored days are not lost',
    () => at(() async {
      final a = await phone();
      server.progress['google1'] = {
        '2028-04-01': {
          'dateKey': '2028-04-01',
          'score': 800,
          'correct': 5,
          'verified': true,
          'completedAt': 0,
        },
      };
      await a.account.signInWithGoogle();
      await a.sync();
      await a.account.deleteAccount();
      await a.container.read(syncProvider.notifier).forgetAccount();
      expect(server.progress, isEmpty);
      server.existingGoogleUid = 'new';
      await a.account.signInWithGoogle();
      await a.sync();
      expect((await a.scores()).keys, ['2028-04-01']);
      expect(server.progress['new']!.keys, ['2028-04-01']);
    }),
  );

  test(
    'account deleted on another phone: this one signs out and can start again',
    () => at(() async {
      final a = await phone();
      await a.account.connect();
      server.deleted.add('guest1');
      await expectLater(
        a.account.updateProfile(),
        throwsA(isA<BackendException>().having((e) => e.reason, 'reason', 'account-deleted')),
      );
      expect(a.container.read(accountProvider).value!.user, isNull);
      await a.account.updateProfile();
      expect(a.container.read(accountProvider).value!.user!.uid, 'guest2');
    }),
  );

  test(
    'switching account fails half-way: signed out, progress untouched',
    () => at(() async {
      final a = await phone();
      await a.addDay('2028-05-01', 500);
      await a.account.connect();
      server.existingGoogleUid = 'old';
      server.failWith['deleteAccount'] = ['server-error'];
      await expectLater(a.account.switchToGoogle(), throwsA(isA<BackendException>()));
      expect(a.container.read(accountProvider).value!.user!.uid, 'guest1');
      await a.account.switchToGoogle();
      expect(a.container.read(accountProvider).value!.isGoogle, isTrue);
      expect(await a.scores(), {'2028-05-01': 500});
    }),
  );

  test('SDK error codes become reasons the app can explain', () {
    expect(reasonForCode('unavailable'), 'offline');
    expect(reasonForCode('network-request-failed'), 'offline');
    expect(reasonForCode('deadline-exceeded'), 'offline');
    expect(reasonForCode('unauthenticated'), 'app-check');
    expect(reasonForCode('user-disabled'), 'banned');
    expect(reasonForCode('something-new'), 'server-error');
    for (final r in ['offline', 'app-check', 'banned', 'server-error', 'unknown']) {
      expect(BackendException(r).message, isNotEmpty);
    }
  });

  test('a build without Firebase settings has no backend', () async {
    const b = DisabledBackend();
    expect(b.isConfigured, isFalse);
    expect(await b.currentUser(), isNull);
    await b.signOut();
    for (final f in <Future<Object?> Function()>[
      b.ensureSignedIn,
      b.signInWithGoogle,
      b.switchToGoogle,
      () => b.call('x'),
      () => b.leaderboard('x', limit: 1),
    ]) {
      await expectLater(f(), throwsA(isA<BackendException>()));
    }
  });
}
