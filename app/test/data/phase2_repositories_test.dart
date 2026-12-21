import 'package:brain_battle/data/achievement_repository.dart';
import 'package:brain_battle/data/challenge_repository.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/data/play_repository.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/achievements.dart';
import 'package:brain_battle/domain/challenge_code.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/progression.dart';
import 'package:brain_battle/domain/scoring.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

PuzzleOutcome outcome(
  String id, {
  PuzzleCategory category = PuzzleCategory.logic,
  bool correct = true,
  int speed = 50,
}) => PuzzleOutcome(
  puzzleId: id,
  category: category,
  cNum: correct ? 1 : 0,
  cDen: 1,
  timeMs: 4000,
  timedOut: false,
  score: PuzzleScore(base: correct ? 100 : 0, speed: correct ? speed : 0),
);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late PlayRepository plays;
  late ChallengeRepository challenges;
  late AchievementRepository achievements;
  late ProgressRepository progress;
  final now = DateTime.utc(2027, 1, 5, 12);
  const ids = ['plog-000001', 'plog-000002', 'plog-000003', 'plog-000004', 'plog-000005'];

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    plays = PlayRepository(db);
    challenges = ChallengeRepository(db, plays);
    achievements = AchievementRepository(db);
    progress = ProgressRepository(db);
  });
  tearDown(() => db.close());

  Future<StoredPlay> finishPractice({DateTime? at, int n = 5}) async {
    final t = at ?? now;
    final p = await plays.start(
      kind: PlayKind.practice,
      category: PuzzleCategory.logic,
      bankVersion: 'practice-1.0',
      puzzleIds: ids.take(n).toList(),
      nowUtc: t,
    );
    for (var i = 0; i < n; i++) {
      await plays.recordOutcome(
        id: p.id,
        position: i,
        outcome: outcome(ids[i], correct: i.isEven),
        answer: null,
        hintUsed: i == 1,
        nowUtc: t,
      );
    }
    return (await plays.play(p.id))!;
  }

  Future<void> completeDaily(String day, int score) async {
    await progress.startSession(dateKey: day, bankVersion: 'v', puzzleIds: ids, nowUtc: now);
    await progress.completeSession(dateKey: day, totalScore: score, nowUtc: now);
  }

  group('PlayRepository', () {
    test('records each position once, completes on the last and totals the score', () async {
      final p = await finishPractice();
      expect(p.isCompleted, isTrue);
      expect(p.results, hasLength(5));
      expect(p.score, 3 * 150);
      expect(p.totalScore, 3 * 150);
      expect(p.firstTryCorrect, 3);
      expect(p.results[1].hintUsed, isTrue);
      // A duplicate write (e.g. a double tap) is ignored.
      await plays.recordOutcome(
        id: p.id,
        position: 4,
        outcome: outcome(ids[4], speed: 99),
        answer: null,
        hintUsed: false,
        nowUtc: now,
      );
      expect((await plays.play(p.id))!.score, 3 * 150);
    });

    test('resumes an unfinished session where it stopped', () async {
      final p = await plays.start(
        kind: PlayKind.practice,
        bankVersion: 'practice-1.0',
        puzzleIds: ids,
        nowUtc: now,
      );
      await plays.recordOutcome(
        id: p.id,
        position: 0,
        outcome: outcome(ids[0]),
        answer: null,
        hintUsed: false,
        nowUtc: now,
      );
      await plays.saveElapsed(p.id, 2500);
      final resumed = (await plays.unfinished(PlayKind.practice))!;
      expect(resumed.id, p.id);
      expect((resumed.currentIndex, resumed.currentElapsedMs), (1, 2500));
      expect(resumed.category, isNull); // Mixed
    });

    test('starting a new session abandons the old unfinished one of that kind only', () async {
      final a = await plays.start(
        kind: PlayKind.practice,
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      final c = await plays.start(
        kind: PlayKind.challenge,
        challengeCode: '2020000H',
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      final b = await plays.start(
        kind: PlayKind.practice,
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      expect((await plays.play(a.id))!.status, PlayStatus.abandoned);
      expect((await plays.unfinished(PlayKind.practice))!.id, b.id);
      expect((await plays.unfinished(PlayKind.challenge))!.id, c.id);
    });

    test('a retry replaces the result once, keeps first-try accuracy', () async {
      final p = await plays.start(
        kind: PlayKind.practice,
        bankVersion: 'b',
        puzzleIds: ids.take(2).toList(),
        nowUtc: now,
      );
      await plays.recordOutcome(
        id: p.id,
        position: 0,
        outcome: outcome(ids[0], correct: false),
        answer: null,
        hintUsed: false,
        nowUtc: now,
      );
      await plays.recordRetry(
        id: p.id,
        position: 0,
        outcome: outcome(ids[0], speed: 80).withoutSpeedBonus(),
        answer: null,
      );
      // A second retry is ignored.
      await plays.recordRetry(id: p.id, position: 0, outcome: outcome(ids[0]), answer: null);
      final r = (await plays.play(p.id))!.results.single;
      expect(r.retried, isTrue);
      expect(r.firstTryCorrect, isFalse);
      expect(r.outcome.score.total, 100);
    });

    test('a retry never costs points: the better attempt counts', () async {
      PuzzleOutcome stars(int found, {int speed = 0, bool timedOut = false}) => PuzzleOutcome(
        puzzleId: ids[0],
        category: PuzzleCategory.memory,
        cNum: found,
        cDen: 6,
        timeMs: 4000,
        timedOut: timedOut,
        score: PuzzleScore(base: 100 * found ~/ 6, speed: speed),
      );
      Future<StoredPlay> retryWith(PuzzleOutcome retry) async {
        final p = await plays.start(
          kind: PlayKind.practice,
          bankVersion: 'b',
          puzzleIds: ids.take(1).toList(),
          nowUtc: now,
        );
        await plays.recordOutcome(
          id: p.id,
          position: 0,
          outcome: stars(5, speed: 83),
          answer: null,
          hintUsed: false,
          nowUtc: now,
        );
        final best = await plays.recordRetry(id: p.id, position: 0, outcome: retry, answer: null);
        final stored = (await plays.play(p.id))!;
        expect(best.score.total, stored.results.single.outcome.score.total);
        return stored;
      }

      // All 6 stars: now right, and the 166 points of the fast first try stay.
      final perfect = await retryWith(stars(6));
      expect((perfect.totalScore, perfect.results.single.outcome.isFullyCorrect), (166, true));
      // A timed-out retry changes nothing but the "retried" mark.
      final worse = await retryWith(stars(0, timedOut: true));
      final r = worse.results.single;
      expect(
        (worse.totalScore, r.outcome.cNum, r.outcome.timedOut, r.retried),
        (166, 5, false, true),
      );
    });

    test('a hint survives leaving and is cleared for the next puzzle', () async {
      final p = await plays.start(
        kind: PlayKind.practice,
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      expect(p.currentHintUsed, isFalse);
      await plays.saveHint(p.id, 0, 3000);
      final resumed = (await plays.play(p.id))!;
      expect((resumed.currentHintUsed, resumed.currentElapsedMs), (true, 3000));
      await plays.recordOutcome(
        id: p.id,
        position: 0,
        outcome: outcome(ids[0]),
        answer: null,
        hintUsed: true,
        nowUtc: now,
      );
      await plays.saveHint(p.id, 0, 3000); // late write for the old puzzle: ignored
      expect((await plays.play(p.id))!.currentHintUsed, isFalse);
    });

    test('unfinished challenges with different codes are all kept', () async {
      Future<StoredPlay> start(String code) => plays.start(
        kind: PlayKind.challenge,
        challengeCode: code,
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      final a = await start('2020000H');
      final b = await start('AAAAAAAA');
      expect((await plays.play(a.id))!.status, PlayStatus.inProgress);
      final again = await start('2020000H');
      expect((await plays.play(a.id))!.status, PlayStatus.abandoned);
      expect((await plays.play(b.id))!.status, PlayStatus.inProgress);
      expect((await plays.play(again.id))!.status, PlayStatus.inProgress);
    });

    test('stats, play counts and the 100 XP daily cap', () async {
      for (var i = 0; i < 5; i++) {
        await finishPractice(); // 25 puzzles on one day
      }
      await finishPractice(at: now.add(const Duration(days: 1))); // 5 the next day
      final stats = await plays.practiceStats();
      expect(stats.sessionsCompleted, 6);
      expect(stats.puzzlesAnswered, 30);
      expect(stats.firstTryCorrect, 18);
      expect(stats.accuracyPercent, 60);
      expect(stats.byCategory[PuzzleCategory.logic]!.answered, 30);
      expect(await plays.practiceAnsweredOn('2027-01-05'), 25);
      expect(await plays.practiceXp(), 100 + 25);
      expect((await plays.practicePlayCounts())['plog-000001'], 6);
    });

    test('challenge plays never earn Practice XP or Practice stats', () async {
      final p = await plays.start(
        kind: PlayKind.challenge,
        challengeCode: '2020000H',
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      for (var i = 0; i < 5; i++) {
        await plays.recordOutcome(
          id: p.id,
          position: i,
          outcome: outcome(ids[i]),
          answer: null,
          hintUsed: false,
          nowUtc: now,
        );
      }
      expect(await plays.practiceXp(), 0);
      expect((await plays.practiceStats()).puzzlesAnswered, 0);
    });

    test('Practice never changes Daily scores, streak or Brain Score', () async {
      await completeDaily('2027-01-04', 640);
      final before = await progress.completedScores();
      for (var i = 0; i < 4; i++) {
        await finishPractice();
      }
      final after = await progress.completedScores();
      expect(after, before);
      expect(computeBrainScore(after).value, 640);
      expect(computeStreak(after.keys, '2027-01-05').current, 1);
    });
  });

  group('ChallengeRepository', () {
    final code = ChallengeCode(bankMajor: 1, seed: 4242);

    test('saves once, fills a missing claimed score, attaches the play', () async {
      await challenges.save(code: code, role: ChallengeRole.received, nowUtc: now);
      await challenges.save(
        code: code,
        role: ChallengeRole.created,
        claimedScore: 700,
        nowUtc: now,
      );
      await challenges.save(code: code, role: ChallengeRole.received, claimedScore: 1, nowUtc: now);
      var c = (await challenges.challenge(code))!;
      expect((c.role, c.claimedScore, c.myScore), (ChallengeRole.received, 700, null));

      final p = await plays.start(
        kind: PlayKind.challenge,
        challengeCode: code.canonical,
        bankVersion: 'b',
        puzzleIds: ids,
        nowUtc: now,
      );
      await challenges.attachPlay(code, p.id);
      for (var i = 0; i < 5; i++) {
        await plays.recordOutcome(
          id: p.id,
          position: i,
          outcome: outcome(ids[i]),
          answer: null,
          hintUsed: false,
          nowUtc: now,
        );
      }
      c = (await challenges.challenge(code))!;
      expect(c.myScore, 750);
      expect(await challenges.history(), hasLength(1));
    });

    test('a saved version-1 challenge still loads and selects the same code', () async {
      final old = ChallengeCode(version: 1, bankMajor: 1, seed: 3000000);
      await challenges.save(
        code: old,
        role: ChallengeRole.received,
        claimedScore: 500,
        nowUtc: now,
      );
      final loaded = (await challenges.challenge(old))!;
      expect(loaded.code, old);
      expect(loaded.code.version, 1);
      expect(loaded.code.seed, 3000000);
      expect((await challenges.history()).single.code.canonical, old.canonical);
    });

    test('Challenger needs a created challenge that was shared; Rival a finished '
        'received one', () async {
      await challenges.save(code: code, role: ChallengeRole.created, nowUtc: now);
      expect(await achievements.unlockEarned(nowUtc: now), isEmpty);
      await challenges.markShared(code, now);
      expect(await achievements.unlockEarned(nowUtc: now), [Achievement.challenger]);

      final other = ChallengeCode(bankMajor: 1, seed: 1);
      await challenges.save(code: other, role: ChallengeRole.received, nowUtc: now);
      final p = await plays.start(
        kind: PlayKind.challenge,
        challengeCode: other.canonical,
        bankVersion: 'b',
        puzzleIds: ids.take(1).toList(),
        nowUtc: now,
      );
      await challenges.attachPlay(other, p.id);
      expect(await achievements.unlockEarned(nowUtc: now), isEmpty);
      await plays.recordOutcome(
        id: p.id,
        position: 0,
        outcome: outcome(ids[0]),
        answer: null,
        hintUsed: false,
        nowUtc: now,
      );
      expect(await achievements.unlockEarned(nowUtc: now), [Achievement.rival]);
    });
  });

  group('AchievementRepository', () {
    test('unlocks only once, keeps the first unlock time', () async {
      await completeDaily('2027-01-04', 400);
      expect(await achievements.unlockEarned(nowUtc: now), [Achievement.firstDaily]);
      expect(await achievements.unlockEarned(nowUtc: now.add(const Duration(days: 1))), isEmpty);
      final unlocked = await achievements.unlocked();
      expect(unlocked.keys, [Achievement.firstDaily]);
      expect(unlocked[Achievement.firstDaily]!.isAtSameMomentAs(now), isTrue);
    });

    test('Practice never unlocks Daily achievements', () async {
      for (var i = 0; i < 12; i++) {
        await finishPractice();
      }
      expect(await achievements.unlockEarned(nowUtc: now), isEmpty);
      final p = await achievements.progress('2027-01-05');
      expect(p.where((x) => x.current > 0), isEmpty);
    });

    test('Speed Demon and streak progress come from Daily history', () async {
      await completeDaily('2027-01-03', 950);
      await completeDaily('2027-01-04', 300);
      await completeDaily('2027-01-05', 300);
      final fresh = await achievements.unlockEarned(nowUtc: now);
      expect(fresh, containsAll([Achievement.speedDemon, Achievement.streak3]));
      expect(fresh, isNot(contains(Achievement.streak7)));
      final p = await achievements.progress('2027-01-05');
      expect(p.firstWhere((x) => x.achievement == Achievement.streak7).current, 3);
    });
  });
}
