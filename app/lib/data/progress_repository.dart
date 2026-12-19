import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/grading.dart';
import '../domain/models/answer.dart';
import '../domain/models/puzzle_category.dart';
import '../domain/scoring.dart';
import 'db/app_database.dart';

enum SessionStatus { inProgress, completed }

/// A stored Daily 5 session.
class StoredSession {
  const StoredSession({
    required this.dateKey,
    required this.bankVersion,
    required this.puzzleIds,
    required this.currentIndex,
    required this.currentElapsedMs,
    required this.status,
    required this.totalScore,
    required this.outcomes,
  });

  final String dateKey;
  final String bankVersion;
  final List<String> puzzleIds;
  final int currentIndex;
  final int currentElapsedMs;
  final SessionStatus status;
  final int? totalScore;
  final List<PuzzleOutcome> outcomes;

  bool get isCompleted => status == SessionStatus.completed;
}

/// Offline progress: Daily 5 sessions and per-puzzle results (Drift).
class ProgressRepository {
  ProgressRepository(this._db);

  final AppDatabase _db;

  Future<StoredSession?> session(String dateKey) async {
    final row = await (_db.select(
      _db.dailySessions,
    )..where((s) => s.dateKey.equals(dateKey))).getSingleOrNull();
    if (row == null) return null;
    final results =
        await (_db.select(_db.puzzleResults)
              ..where((r) => r.dateKey.equals(dateKey))
              ..orderBy([(r) => OrderingTerm.asc(r.position)]))
            .get();
    return _toStored(row, results);
  }

  /// Creates the session for [dateKey] unless one exists; returns the stored
  /// session either way (so a second tap on Play cannot reset progress).
  Future<StoredSession> startSession({
    required String dateKey,
    required String bankVersion,
    required List<String> puzzleIds,
    required DateTime nowUtc,
  }) async {
    await _db
        .into(_db.dailySessions)
        .insert(
          DailySessionsCompanion.insert(
            dateKey: dateKey,
            bankVersion: bankVersion,
            scoringVersion: scoringVersion,
            puzzleIds: jsonEncode(puzzleIds),
            status: 'in_progress',
            startedAt: nowUtc,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return (await session(dateKey))!;
  }

  /// Saves the time already spent on the current puzzle.
  Future<void> saveElapsed(String dateKey, int elapsedMs) async {
    await (_db.update(_db.dailySessions)
          ..where((s) => s.dateKey.equals(dateKey) & s.status.equals('in_progress')))
        .write(DailySessionsCompanion(currentElapsedMs: Value(elapsedMs)));
  }

  /// Stores one puzzle's outcome and advances the session, atomically.
  /// Recording the same position twice keeps the first result. Recording
  /// the last position also completes the session in the same transaction,
  /// so closing the app on the last feedback screen cannot lose or replay it.
  Future<void> recordOutcome({
    required String dateKey,
    required int position,
    required PuzzleOutcome outcome,
    required PlayerAnswer? answer,
    required DateTime nowUtc,
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.puzzleResults)
          .insert(
            PuzzleResultsCompanion.insert(
              dateKey: dateKey,
              position: position,
              puzzleId: outcome.puzzleId,
              category: outcome.category.id,
              cNum: outcome.cNum,
              cDen: outcome.cDen,
              timeMs: outcome.timeMs,
              timedOut: outcome.timedOut,
              baseScore: outcome.score.base,
              speedScore: outcome.score.speed,
              answerJson: Value(answer == null ? null : jsonEncode(answer.toJson())),
              answeredAt: nowUtc,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await (_db.update(_db.dailySessions)..where(
            (s) =>
                s.dateKey.equals(dateKey) &
                s.status.equals('in_progress') &
                s.currentIndex.equals(position),
          ))
          .write(
            DailySessionsCompanion(
              currentIndex: Value(position + 1),
              currentElapsedMs: const Value(0),
            ),
          );
      final row = await (_db.select(
        _db.dailySessions,
      )..where((s) => s.dateKey.equals(dateKey))).getSingleOrNull();
      if (row == null || row.status != 'in_progress') return;
      final count = (jsonDecode(row.puzzleIds) as List).length;
      if (row.currentIndex < count) return;
      final results = await (_db.select(
        _db.puzzleResults,
      )..where((r) => r.dateKey.equals(dateKey))).get();
      await completeSession(
        dateKey: dateKey,
        totalScore: results.fold(0, (sum, r) => sum + r.baseScore + r.speedScore),
        nowUtc: nowUtc,
      );
    });
  }

  /// Marks the session completed with its final score.
  Future<void> completeSession({
    required String dateKey,
    required int totalScore,
    required DateTime nowUtc,
  }) async {
    await (_db.update(
      _db.dailySessions,
    )..where((s) => s.dateKey.equals(dateKey) & s.status.equals('in_progress'))).write(
      DailySessionsCompanion(
        status: const Value('completed'),
        totalScore: Value(totalScore),
        completedAt: Value(nowUtc),
      ),
    );
  }

  /// Day key → score for every completed Daily 5.
  Future<Map<String, int>> completedScores() async {
    final rows = await (_db.select(
      _db.dailySessions,
    )..where((s) => s.status.equals('completed'))).get();
    return {for (final r in rows) r.dateKey: r.totalScore ?? 0};
  }

  StoredSession _toStored(DailySessionRow row, List<PuzzleResultRow> results) {
    return StoredSession(
      dateKey: row.dateKey,
      bankVersion: row.bankVersion,
      puzzleIds: List<String>.from(jsonDecode(row.puzzleIds) as List),
      currentIndex: row.currentIndex,
      currentElapsedMs: row.currentElapsedMs,
      status: row.status == 'completed' ? SessionStatus.completed : SessionStatus.inProgress,
      totalScore: row.totalScore,
      outcomes: [
        for (final r in results)
          PuzzleOutcome(
            puzzleId: r.puzzleId,
            category: PuzzleCategory.tryParse(r.category) ?? PuzzleCategory.logic,
            cNum: r.cNum,
            cDen: r.cDen,
            timeMs: r.timeMs,
            timedOut: r.timedOut,
            score: PuzzleScore(base: r.baseScore, speed: r.speedScore),
          ),
      ],
    );
  }
}
