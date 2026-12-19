import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/scoring.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

PuzzleOutcome outcome(String id, int score) => PuzzleOutcome(
  puzzleId: id,
  category: PuzzleCategory.logic,
  cNum: 1,
  cDen: 1,
  timeMs: 5000,
  timedOut: false,
  score: PuzzleScore(base: 100, speed: score - 100),
);

void main() {
  late AppDatabase db;
  late ProgressRepository repo;
  final now = DateTime.utc(2027, 1, 1, 12);
  const ids = ['a', 'b', 'c', 'd', 'e'];

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    repo = ProgressRepository(db);
  });
  tearDown(() => db.close());

  test('startSession creates once and never resets progress', () async {
    final s = await repo.startSession(
      dateKey: '2027-01-01',
      bankVersion: 'v',
      puzzleIds: ids,
      nowUtc: now,
    );
    expect(s.puzzleIds, ids);
    expect(s.currentIndex, 0);
    await repo.recordOutcome(
      dateKey: '2027-01-01',
      position: 0,
      outcome: outcome('a', 150),
      answer: const ChoiceAnswer('x'),
      nowUtc: now,
    );
    final again = await repo.startSession(
      dateKey: '2027-01-01',
      bankVersion: 'v',
      puzzleIds: ['z'],
      nowUtc: now,
    );
    expect(again.puzzleIds, ids);
    expect(again.currentIndex, 1);
  });

  test('recordOutcome advances the index, resets elapsed, ignores duplicates', () async {
    await repo.startSession(dateKey: '2027-01-01', bankVersion: 'v', puzzleIds: ids, nowUtc: now);
    await repo.saveElapsed('2027-01-01', 4200);
    expect((await repo.session('2027-01-01'))!.currentElapsedMs, 4200);
    await repo.recordOutcome(
      dateKey: '2027-01-01',
      position: 0,
      outcome: outcome('a', 180),
      answer: null,
      nowUtc: now,
    );
    await repo.recordOutcome(
      dateKey: '2027-01-01',
      position: 0,
      outcome: outcome('a', 100),
      answer: null,
      nowUtc: now,
    );
    final s = (await repo.session('2027-01-01'))!;
    expect(s.currentIndex, 1);
    expect(s.currentElapsedMs, 0);
    expect(s.outcomes.single.score.total, 180);
  });

  test('completeSession stores the score; completed sessions ignore elapsed saves', () async {
    await repo.startSession(dateKey: '2027-01-01', bankVersion: 'v', puzzleIds: ids, nowUtc: now);
    for (var i = 0; i < 5; i++) {
      await repo.recordOutcome(
        dateKey: '2027-01-01',
        position: i,
        outcome: outcome(ids[i], 160),
        answer: null,
        nowUtc: now,
      );
    }
    await repo.completeSession(dateKey: '2027-01-01', totalScore: 800, nowUtc: now);
    await repo.saveElapsed('2027-01-01', 999);
    final s = (await repo.session('2027-01-01'))!;
    expect(s.isCompleted, isTrue);
    expect(s.totalScore, 800);
    expect(s.outcomes.length, 5);
    expect(await repo.completedScores(), {'2027-01-01': 800});
  });

  test('in-progress sessions are not counted as completed', () async {
    await repo.startSession(dateKey: '2027-01-02', bankVersion: 'v', puzzleIds: ids, nowUtc: now);
    expect(await repo.completedScores(), isEmpty);
  });

  test('recording the last position completes the session with the summed score', () async {
    await repo.startSession(dateKey: '2027-01-01', bankVersion: 'v', puzzleIds: ids, nowUtc: now);
    for (var i = 0; i < 5; i++) {
      final before = (await repo.session('2027-01-01'))!;
      expect(before.isCompleted, isFalse);
      await repo.recordOutcome(
        dateKey: '2027-01-01',
        position: i,
        outcome: outcome(ids[i], 150 + i),
        answer: null,
        nowUtc: now,
      );
    }
    final s = (await repo.session('2027-01-01'))!;
    expect(s.isCompleted, isTrue);
    expect(s.totalScore, 150 + 151 + 152 + 153 + 154);
    expect(await repo.completedScores(), {'2027-01-01': 760});
  });
}
