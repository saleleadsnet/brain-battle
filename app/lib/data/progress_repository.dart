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
    this.isVerified = false,
    this.attemptId,
    this.idempotencyKey,
    this.verifiedAt,
  });

  final String dateKey;
  final String bankVersion;
  final List<String> puzzleIds;
  final int currentIndex;
  final int currentElapsedMs;
  final SessionStatus status;
  final int? totalScore;
  final List<PuzzleOutcome> outcomes;

  /// Played online and scored by the server (GDD §6.4).
  final bool isVerified;
  final String? attemptId;
  final String? idempotencyKey;
  final DateTime? verifiedAt;

  bool get isCompleted => status == SessionStatus.completed;

  /// Finished online, but the server's confirmation has not arrived yet.
  bool get awaitsVerification => isVerified && isCompleted && verifiedAt == null;
}

/// A finished day as it travels to and from the player's account.
class ProgressDay {
  const ProgressDay({
    required this.dateKey,
    required this.score,
    required this.correct,
    required this.verified,
    required this.completedAt,
  });

  factory ProgressDay.fromJson(Map<String, Object?> j) => ProgressDay(
    dateKey: j['dateKey']! as String,
    score: (j['score']! as num).toInt(),
    correct: (j['correct']! as num).toInt(),
    verified: j['verified'] == true,
    completedAt: DateTime.fromMillisecondsSinceEpoch(
      (j['completedAt']! as num).toInt(),
      isUtc: true,
    ),
  );

  final String dateKey;
  final int score;
  final int correct;
  final bool verified;
  final DateTime completedAt;

  Map<String, Object?> toJson() => {
    'dateKey': dateKey,
    'score': score,
    'correct': correct,
    'verified': verified,
    'completedAt': completedAt.millisecondsSinceEpoch,
  };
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

  /// Creates the session of a verified Daily unless the day has one already.
  Future<StoredSession> startVerifiedSession({
    required String dateKey,
    required String attemptId,
    required String idempotencyKey,
    required String bankVersion,
    required int scoringVersion,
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
            mode: const Value('verified'),
            attemptId: Value(attemptId),
            idempotencyKey: Value(idempotencyKey),
          ),
          mode: InsertMode.insertOrIgnore,
        );
    return (await session(dateKey))!;
  }

  /// Removes an unfinished online Daily so the day can be played offline.
  Future<void> discardUnfinishedVerified(String dateKey) =>
      (_db.delete(_db.dailySessions)..where(
            (s) =>
                s.dateKey.equals(dateKey) &
                s.mode.equals('verified') &
                s.status.equals('in_progress'),
          ))
          .go();

  /// Finished online sessions the server has not confirmed yet.
  Future<List<StoredSession>> awaitingVerification() async {
    final rows =
        await (_db.select(_db.dailySessions)..where(
              (s) =>
                  s.mode.equals('verified') & s.status.equals('completed') & s.verifiedAt.isNull(),
            ))
            .get();
    return [for (final r in rows) (await session(r.dateKey))!];
  }

  /// Records the server's final word on a verified Daily.
  Future<void> markVerified(String dateKey, {required int score, required DateTime nowUtc}) =>
      (_db.update(_db.dailySessions)
            ..where((s) => s.dateKey.equals(dateKey) & s.mode.equals('verified')))
          .write(DailySessionsCompanion(totalScore: Value(score), verifiedAt: Value(nowUtc)));

  /// The server will never confirm this day (e.g. its account was deleted):
  /// keep the result, but as an ordinary offline one.
  Future<void> markUnverified(String dateKey) =>
      (_db.update(_db.dailySessions)..where((s) => s.dateKey.equals(dateKey))).write(
        const DailySessionsCompanion(mode: Value('local')),
      );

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

  /// Day key → score for every completed Daily 5: played on this phone or
  /// restored from the player's account. If a day exists in both, a verified
  /// result beats an offline one, otherwise this phone's result counts.
  Future<Map<String, int>> completedScores() async {
    final rows = await _completedRows();
    final cloud = await _db.select(_db.cloudDays).get();
    final verifiedHere = {
      for (final r in rows)
        if (r.mode == 'verified') r.dateKey,
    };
    return {
      for (final d in cloud) d.dateKey: d.score,
      for (final r in rows)
        if (!cloud.any((d) => d.dateKey == r.dateKey && d.verified) ||
            verifiedHere.contains(r.dateKey))
          r.dateKey: r.totalScore ?? 0,
    };
  }

  Future<List<DailySessionRow>> _completedRows() =>
      (_db.select(_db.dailySessions)..where((s) => s.status.equals('completed'))).get();

  /// The latest day finished on this phone. Only these days can show that
  /// the clock was moved back; restored days come from other clocks.
  Future<String?> latestPlayedDay() async {
    final keys = [for (final r in await _completedRows()) r.dateKey]..sort();
    return keys.isEmpty ? null : keys.last;
  }

  /// A day restored from the account, or null.
  Future<ProgressDay?> cloudDay(String dateKey) async {
    final r = await (_db.select(
      _db.cloudDays,
    )..where((d) => d.dateKey.equals(dateKey))).getSingleOrNull();
    return r == null ? null : _cloudDay(r);
  }

  static ProgressDay _cloudDay(CloudDayRow r) => ProgressDay(
    dateKey: r.dateKey,
    score: r.score,
    correct: r.correct,
    verified: r.verified,
    completedAt: r.completedAt,
  );

  /// Finished days that have not reached the account yet, oldest first. A day
  /// still waiting for the server's confirmation is held back, so it can
  /// never be stored as an unverified one.
  Future<List<ProgressDay>> unsyncedDays({int limit = 400}) async {
    final rows =
        await (_db.select(_db.dailySessions)
              ..where(
                (s) =>
                    s.status.equals('completed') &
                    s.syncedAt.isNull() &
                    (s.mode.equals('verified').not() | s.verifiedAt.isNotNull()),
              )
              ..orderBy([(s) => OrderingTerm.asc(s.dateKey)])
              ..limit(limit))
            .get();
    final days = <ProgressDay>[];
    for (final r in rows) {
      final s = (await session(r.dateKey))!;
      days.add(
        ProgressDay(
          dateKey: r.dateKey,
          score: r.totalScore ?? 0,
          correct: s.outcomes.where((o) => o.isFullyCorrect).length,
          verified: s.isVerified,
          completedAt: r.completedAt ?? r.startedAt,
        ),
      );
    }
    return days;
  }

  Future<List<ProgressDay>> cloudDays() async => [
    for (final r in await _db.select(_db.cloudDays).get()) _cloudDay(r),
  ];

  /// Stores the merged account history after a sync: marks [sent] as synced
  /// and keeps every day this phone did not play itself.
  Future<void> saveSynced({
    required Iterable<String> sent,
    required List<ProgressDay> merged,
    required DateTime nowUtc,
  }) => _db.transaction(() async {
    // The server leaves out days that have not begun yet by its clock.
    final stored = {for (final d in merged) d.dateKey};
    final arrived = sent.where(stored.contains).toList();
    await (_db.update(_db.dailySessions)..where((s) => s.dateKey.isIn(arrived))).write(
      DailySessionsCompanion(syncedAt: Value(nowUtc)),
    );
    final played = {for (final r in await _completedRows()) r.dateKey: r};
    for (final d in merged) {
      final mine = played[d.dateKey];
      // Kept beside this phone's own result only if it is worth more.
      if (mine != null && (!d.verified || mine.mode == 'verified')) continue;
      await _db
          .into(_db.cloudDays)
          .insertOnConflictUpdate(
            CloudDaysCompanion.insert(
              dateKey: d.dateKey,
              score: d.score,
              correct: d.correct,
              verified: d.verified,
              completedAt: d.completedAt,
            ),
          );
    }
  });

  /// Another account signs in: send this phone's days to it, and drop the
  /// days restored from the previous account if [forgetCloud].
  Future<void> resetSync({required bool forgetCloud}) => _db.transaction(() async {
    await _db.update(_db.dailySessions).write(const DailySessionsCompanion(syncedAt: Value(null)));
    if (forgetCloud) await _db.delete(_db.cloudDays).go();
  });

  StoredSession _toStored(DailySessionRow row, List<PuzzleResultRow> results) {
    return StoredSession(
      dateKey: row.dateKey,
      bankVersion: row.bankVersion,
      puzzleIds: List<String>.from(jsonDecode(row.puzzleIds) as List),
      currentIndex: row.currentIndex,
      currentElapsedMs: row.currentElapsedMs,
      status: row.status == 'completed' ? SessionStatus.completed : SessionStatus.inProgress,
      totalScore: row.totalScore,
      isVerified: row.mode == 'verified',
      attemptId: row.attemptId,
      idempotencyKey: row.idempotencyKey,
      verifiedAt: row.verifiedAt,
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
