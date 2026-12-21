import 'dart:convert';

import 'package:drift/drift.dart';

import '../core/date_keys.dart';
import '../domain/grading.dart';
import '../domain/models/answer.dart';
import '../domain/models/puzzle_category.dart';
import '../domain/practice.dart';
import '../domain/scoring.dart';
import 'db/app_database.dart';

/// Practice session or friend-challenge play.
enum PlayKind {
  practice('practice'),
  challenge('challenge');

  const PlayKind(this.id);
  final String id;

  static PlayKind parse(String id) => id == 'challenge' ? challenge : practice;
}

enum PlayStatus { inProgress, completed, abandoned }

/// One stored result of a play session.
class PlayOutcome {
  const PlayOutcome({
    required this.outcome,
    required this.hintUsed,
    required this.retried,
    required this.firstTryCorrect,
  });

  final PuzzleOutcome outcome;
  final bool hintUsed;
  final bool retried;
  final bool firstTryCorrect;
}

/// A stored Practice session or challenge play.
class StoredPlay {
  const StoredPlay({
    required this.id,
    required this.kind,
    required this.category,
    required this.challengeCode,
    required this.puzzleIds,
    required this.currentIndex,
    required this.currentElapsedMs,
    required this.currentHintUsed,
    required this.status,
    required this.totalScore,
    required this.startedAt,
    required this.completedAt,
    required this.results,
  });

  final int id;
  final PlayKind kind;
  final PuzzleCategory? category;
  final String? challengeCode;
  final List<String> puzzleIds;
  final int currentIndex;
  final int currentElapsedMs;

  /// A hint was taken on the puzzle at [currentIndex].
  final bool currentHintUsed;
  final PlayStatus status;
  final int? totalScore;
  final DateTime startedAt;
  final DateTime? completedAt;
  final List<PlayOutcome> results;

  bool get isCompleted => status == PlayStatus.completed;
  int get score => results.fold(0, (s, r) => s + r.outcome.score.total);
  int get firstTryCorrect => results.where((r) => r.firstTryCorrect).length;
  int get totalTimeMs => results.fold(0, (s, r) => s + r.outcome.timeMs);
}

/// Aggregate Practice statistics (never mixed with Daily).
class PracticeStats {
  const PracticeStats({
    required this.sessionsCompleted,
    required this.puzzlesAnswered,
    required this.firstTryCorrect,
    required this.totalTimeMs,
    required this.byCategory,
  });

  final int sessionsCompleted;
  final int puzzlesAnswered;
  final int firstTryCorrect;
  final int totalTimeMs;
  final Map<PuzzleCategory, CategoryPracticeStats> byCategory;

  int get accuracyPercent => puzzlesAnswered == 0 ? 0 : 100 * firstTryCorrect ~/ puzzlesAnswered;
  int get averageTimeMs => puzzlesAnswered == 0 ? 0 : totalTimeMs ~/ puzzlesAnswered;
}

class CategoryPracticeStats {
  const CategoryPracticeStats({
    required this.answered,
    required this.firstTryCorrect,
    required this.totalTimeMs,
  });

  final int answered;
  final int firstTryCorrect;
  final int totalTimeMs;

  int get accuracyPercent => answered == 0 ? 0 : 100 * firstTryCorrect ~/ answered;
  int get averageTimeMs => answered == 0 ? 0 : totalTimeMs ~/ answered;
}

/// Persistence for Practice sessions and friend-challenge plays.
class PlayRepository {
  PlayRepository(this._db);

  final AppDatabase _db;

  /// Starts a play and abandons the unfinished play it replaces: the one
  /// resumable Practice session, or an earlier play of the same challenge
  /// code. Unfinished plays of other challenges stay resumable.
  Future<StoredPlay> start({
    required PlayKind kind,
    PuzzleCategory? category,
    String? challengeCode,
    required String bankVersion,
    required List<String> puzzleIds,
    required DateTime nowUtc,
  }) async {
    final id = await _db.transaction(() async {
      await (_db.update(_db.playSessions)..where((s) {
            final unfinished = s.kind.equals(kind.id) & s.status.equals('in_progress');
            return challengeCode == null
                ? unfinished
                : unfinished & s.challengeCode.equals(challengeCode);
          }))
          .write(const PlaySessionsCompanion(status: Value('abandoned')));
      return _db
          .into(_db.playSessions)
          .insert(
            PlaySessionsCompanion.insert(
              kind: kind.id,
              category: Value(category?.id),
              challengeCode: Value(challengeCode),
              bankVersion: bankVersion,
              scoringVersion: scoringVersion,
              puzzleIds: jsonEncode(puzzleIds),
              status: 'in_progress',
              startedAt: nowUtc,
            ),
          );
    });
    return (await play(id))!;
  }

  Future<StoredPlay?> play(int id) async {
    final row = await (_db.select(
      _db.playSessions,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _toStored(row);
  }

  /// The newest unfinished play of [kind], if any.
  Future<StoredPlay?> unfinished(PlayKind kind) async {
    final row =
        await (_db.select(_db.playSessions)
              ..where((s) => s.kind.equals(kind.id) & s.status.equals('in_progress'))
              ..orderBy([(s) => OrderingTerm.desc(s.id)])
              ..limit(1))
            .getSingleOrNull();
    return row == null ? null : _toStored(row);
  }

  Future<void> saveElapsed(int id, int elapsedMs) async {
    await (_db.update(_db.playSessions)
          ..where((s) => s.id.equals(id) & s.status.equals('in_progress')))
        .write(PlaySessionsCompanion(currentElapsedMs: Value(elapsedMs)));
  }

  /// Remembers that a hint was taken on the puzzle at [position], with the
  /// time spent so far, so a resumed session still knows about it.
  Future<void> saveHint(int id, int position, int elapsedMs) async {
    await (_db.update(_db.playSessions)..where(
          (s) => s.id.equals(id) & s.status.equals('in_progress') & s.currentIndex.equals(position),
        ))
        .write(
          PlaySessionsCompanion(
            currentHintUsed: const Value(true),
            currentElapsedMs: Value(elapsedMs),
          ),
        );
  }

  /// Stores the first attempt at [position] and advances the session.
  /// A second call for the same position is ignored. The last position also
  /// completes the play (same transaction).
  Future<void> recordOutcome({
    required int id,
    required int position,
    required PuzzleOutcome outcome,
    required PlayerAnswer? answer,
    required bool hintUsed,
    required DateTime nowUtc,
  }) async {
    await _db.transaction(() async {
      await _db
          .into(_db.playResults)
          .insert(
            PlayResultsCompanion.insert(
              sessionId: id,
              position: position,
              puzzleId: outcome.puzzleId,
              category: outcome.category.id,
              cNum: outcome.cNum,
              cDen: outcome.cDen,
              timeMs: outcome.timeMs,
              timedOut: outcome.timedOut,
              baseScore: outcome.score.base,
              speedScore: outcome.score.speed,
              hintUsed: Value(hintUsed),
              firstTryCorrect: outcome.isFullyCorrect,
              answerJson: Value(answer == null ? null : jsonEncode(answer.toJson())),
              dayKey: dateKeyFor(nowUtc),
              answeredAt: nowUtc,
            ),
            mode: InsertMode.insertOrIgnore,
          );
      await _advance(id, position, nowUtc);
    });
  }

  /// Stores the one allowed retry at [position] (Practice only) and returns
  /// what now counts: the better of both attempts ([PuzzleOutcome.bestOf]), so
  /// a retry never costs points. Keeps `firstTryCorrect` and the original
  /// answer day; the retry is scored without a speed bonus by the caller. A
  /// second retry changes nothing.
  Future<PuzzleOutcome> recordRetry({
    required int id,
    required int position,
    required PuzzleOutcome outcome,
    required PlayerAnswer? answer,
  }) async {
    return _db.transaction(() async {
      final row = await (_db.select(
        _db.playResults,
      )..where((r) => r.sessionId.equals(id) & r.position.equals(position))).getSingle();
      final first = _outcomeOf(row);
      if (row.retried) return first;
      final best = outcome.bestOf(first);
      final retryIsBetter = best.cNum == outcome.cNum && best.timedOut == outcome.timedOut;
      await (_db.update(
        _db.playResults,
      )..where((r) => r.sessionId.equals(id) & r.position.equals(position))).write(
        PlayResultsCompanion(
          cNum: Value(best.cNum),
          cDen: Value(best.cDen),
          timeMs: Value(best.timeMs),
          timedOut: Value(best.timedOut),
          baseScore: Value(best.score.base),
          speedScore: Value(best.score.speed),
          retried: const Value(true),
          answerJson: retryIsBetter
              ? Value(answer == null ? null : jsonEncode(answer.toJson()))
              : const Value.absent(),
        ),
      );
      await _updateTotal(id);
      return best;
    });
  }

  Future<void> _advance(int id, int position, DateTime nowUtc) async {
    await (_db.update(_db.playSessions)..where(
          (s) => s.id.equals(id) & s.status.equals('in_progress') & s.currentIndex.equals(position),
        ))
        .write(
          PlaySessionsCompanion(
            currentIndex: Value(position + 1),
            currentElapsedMs: const Value(0),
            currentHintUsed: const Value(false),
          ),
        );
    final row = await (_db.select(
      _db.playSessions,
    )..where((s) => s.id.equals(id))).getSingleOrNull();
    if (row == null || row.status != 'in_progress') return;
    final count = (jsonDecode(row.puzzleIds) as List).length;
    if (row.currentIndex < count) return;
    await (_db.update(_db.playSessions)..where((s) => s.id.equals(id))).write(
      PlaySessionsCompanion(status: const Value('completed'), completedAt: Value(nowUtc)),
    );
    await _updateTotal(id);
  }

  Future<void> _updateTotal(int id) async {
    final results = await (_db.select(_db.playResults)..where((r) => r.sessionId.equals(id))).get();
    await (_db.update(_db.playSessions)..where((s) => s.id.equals(id))).write(
      PlaySessionsCompanion(
        totalScore: Value(results.fold(0, (s, r) => s! + r.baseScore + r.speedScore)),
      ),
    );
  }

  /// Completed Practice sessions, newest first.
  Future<List<StoredPlay>> practiceHistory({int limit = 20}) async {
    final rows =
        await (_db.select(_db.playSessions)
              ..where((s) => s.kind.equals('practice') & s.status.equals('completed'))
              ..orderBy([(s) => OrderingTerm.desc(s.id)])
              ..limit(limit))
            .get();
    return [for (final r in rows) await _toStored(r)];
  }

  /// How often each puzzle was answered in Practice (least-played first).
  Future<Map<String, int>> practicePlayCounts() async {
    final rows = await _db
        .customSelect(
          'SELECT r.puzzle_id AS id, COUNT(*) AS n FROM play_results r '
          'JOIN play_sessions s ON s.id = r.session_id '
          "WHERE s.kind = 'practice' GROUP BY r.puzzle_id",
          readsFrom: {_db.playResults, _db.playSessions},
        )
        .get();
    return {for (final r in rows) r.read<String>('id'): r.read<int>('n')};
  }

  /// Practice statistics over every answered practice puzzle.
  Future<PracticeStats> practiceStats() async {
    final rows = await (_db.select(_db.playResults).join([
      innerJoin(_db.playSessions, _db.playSessions.id.equalsExp(_db.playResults.sessionId)),
    ])..where(_db.playSessions.kind.equals('practice'))).get();
    final results = [for (final r in rows) r.readTable(_db.playResults)];
    final sessions =
        await (_db.selectOnly(_db.playSessions)
              ..addColumns([_db.playSessions.id.count()])
              ..where(
                _db.playSessions.kind.equals('practice') &
                    _db.playSessions.status.equals('completed'),
              ))
            .map((r) => r.read(_db.playSessions.id.count()) ?? 0)
            .getSingle();
    final byCategory = <PuzzleCategory, CategoryPracticeStats>{};
    for (final c in PuzzleCategory.values) {
      final rs = results.where((r) => r.category == c.id);
      byCategory[c] = CategoryPracticeStats(
        answered: rs.length,
        firstTryCorrect: rs.where((r) => r.firstTryCorrect).length,
        totalTimeMs: rs.fold(0, (s, r) => s + r.timeMs),
      );
    }
    return PracticeStats(
      sessionsCompleted: sessions,
      puzzlesAnswered: results.length,
      firstTryCorrect: results.where((r) => r.firstTryCorrect).length,
      totalTimeMs: results.fold(0, (s, r) => s + r.timeMs),
      byCategory: byCategory,
    );
  }

  /// Practice XP: 5 per answered practice puzzle, at most 100 per UTC day.
  Future<int> practiceXp() async {
    final rows = await _db
        .customSelect(
          'SELECT r.day_key AS d, COUNT(*) AS n FROM play_results r '
          'JOIN play_sessions s ON s.id = r.session_id '
          "WHERE s.kind = 'practice' GROUP BY r.day_key",
          readsFrom: {_db.playResults, _db.playSessions},
        )
        .get();
    return rows.fold<int>(0, (s, r) => s + practiceXpForDay(r.read<int>('n')));
  }

  /// Practice puzzles answered on the UTC day [dayKey] (for "XP left today").
  Future<int> practiceAnsweredOn(String dayKey) async {
    final row = await _db
        .customSelect(
          'SELECT COUNT(*) AS n FROM play_results r '
          'JOIN play_sessions s ON s.id = r.session_id '
          "WHERE s.kind = 'practice' AND r.day_key = ?",
          variables: [Variable.withString(dayKey)],
          readsFrom: {_db.playResults, _db.playSessions},
        )
        .getSingle();
    return row.read<int>('n');
  }

  static PuzzleOutcome _outcomeOf(PlayResultRow r) => PuzzleOutcome(
    puzzleId: r.puzzleId,
    category: PuzzleCategory.tryParse(r.category) ?? PuzzleCategory.logic,
    cNum: r.cNum,
    cDen: r.cDen,
    timeMs: r.timeMs,
    timedOut: r.timedOut,
    score: PuzzleScore(base: r.baseScore, speed: r.speedScore),
  );

  Future<StoredPlay> _toStored(PlaySessionRow row) async {
    final results =
        await (_db.select(_db.playResults)
              ..where((r) => r.sessionId.equals(row.id))
              ..orderBy([(r) => OrderingTerm.asc(r.position)]))
            .get();
    return StoredPlay(
      id: row.id,
      kind: PlayKind.parse(row.kind),
      category: row.category == null ? null : PuzzleCategory.tryParse(row.category),
      challengeCode: row.challengeCode,
      puzzleIds: List<String>.from(jsonDecode(row.puzzleIds) as List),
      currentIndex: row.currentIndex,
      currentElapsedMs: row.currentElapsedMs,
      currentHintUsed: row.currentHintUsed,
      status: switch (row.status) {
        'completed' => PlayStatus.completed,
        'abandoned' => PlayStatus.abandoned,
        _ => PlayStatus.inProgress,
      },
      totalScore: row.totalScore,
      startedAt: row.startedAt,
      completedAt: row.completedAt,
      results: [
        for (final r in results)
          PlayOutcome(
            outcome: _outcomeOf(r),
            hintUsed: r.hintUsed,
            retried: r.retried,
            firstTryCorrect: r.firstTryCorrect,
          ),
      ],
    );
  }
}
