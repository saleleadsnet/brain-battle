import 'package:drift/drift.dart';

import '../core/date_keys.dart';
import '../domain/achievements.dart';
import '../domain/models/puzzle_category.dart';
import '../domain/progression.dart';
import 'db/app_database.dart';

/// An unlocked achievement.
class UnlockedAchievement {
  const UnlockedAchievement(this.achievement, this.unlockedAt);
  final Achievement achievement;
  final DateTime unlockedAt;
}

/// Local achievements (GDD §7): computes progress from stored history and
/// unlocks each achievement exactly once.
class AchievementRepository {
  AchievementRepository(this._db);

  final AppDatabase _db;

  Future<Map<Achievement, DateTime>> unlocked() async {
    final rows = await _db.select(_db.achievements).get();
    return {for (final r in rows) ?Achievement.tryParse(r.id): r.unlockedAt};
  }

  /// Ids and unlock times (ms) that have not reached the account yet.
  Future<Map<String, int>> unsynced() async {
    final rows = await (_db.select(_db.achievements)..where((a) => a.syncedAt.isNull())).get();
    return {for (final r in rows) r.id: r.unlockedAt.millisecondsSinceEpoch};
  }

  /// Stores the account's merged achievements: unlocks the ones earned on
  /// another phone and marks all of them as synced. Unknown ids (a newer app
  /// version) are left alone.
  Future<void> saveSynced(Map<String, int> merged, {required DateTime nowUtc}) =>
      _db.transaction(() async {
        for (final e in merged.entries) {
          if (Achievement.tryParse(e.key) == null) continue;
          await _db
              .into(_db.achievements)
              .insertOnConflictUpdate(
                AchievementsCompanion.insert(
                  id: e.key,
                  unlockedAt: DateTime.fromMillisecondsSinceEpoch(e.value, isUtc: true),
                  syncedAt: Value(nowUtc),
                ),
              );
        }
      });

  Future<void> resetSync() =>
      _db.update(_db.achievements).write(const AchievementsCompanion(syncedAt: Value(null)));

  /// Builds the stats achievements are computed from. [todayKey] bounds the
  /// streak like everywhere else (clock moved back is ignored).
  Future<AchievementStats> stats(String todayKey) async {
    final sessions = await (_db.select(
      _db.dailySessions,
    )..where((s) => s.status.equals('completed'))).get();
    final results = await (_db.select(_db.puzzleResults).join([
      innerJoin(_db.dailySessions, _db.dailySessions.dateKey.equalsExp(_db.puzzleResults.dateKey)),
    ])..where(_db.dailySessions.status.equals('completed'))).get();
    final perfectByDay = <String, int>{};
    final perfectByCategory = <PuzzleCategory, int>{};
    for (final row in results) {
      final r = row.readTable(_db.puzzleResults);
      if (r.timedOut || r.cNum != r.cDen) continue;
      perfectByDay[r.dateKey] = (perfectByDay[r.dateKey] ?? 0) + 1;
      final c = PuzzleCategory.tryParse(r.category);
      if (c != null) perfectByCategory[c] = (perfectByCategory[c] ?? 0) + 1;
    }
    final challenges = await _db.select(_db.challenges).get();
    var sent = 0;
    var completedFriend = 0;
    for (final c in challenges) {
      if (c.role == 'created' && c.sharedAt != null) sent++;
      if (c.role == 'received' && c.sessionId != null) {
        final play = await (_db.select(
          _db.playSessions,
        )..where((s) => s.id.equals(c.sessionId!))).getSingleOrNull();
        if (play?.status == 'completed') completedFriend++;
      }
    }
    for (final c in await _db.select(_db.verifiedChallenges).get()) {
      if (c.role == 'created' && c.sharedAt != null) sent++;
      if (c.role == 'received' && c.myScore != null) completedFriend++;
    }
    // Days restored from the account count too. Only their totals are known,
    // so they add nothing to the per-category or time-of-day achievements.
    final playedKeys = {for (final s in sessions) s.dateKey};
    final cloud = [
      for (final d in await _db.select(_db.cloudDays).get())
        if (!playedKeys.contains(d.dateKey)) d,
    ];
    int best(Iterable<int> scores) => scores.fold(0, (m, s) => s > m ? s : m);
    int localHour(DailySessionRow s) => (s.completedAt ?? s.startedAt).toLocal().hour;
    return AchievementStats(
      dailiesCompleted: sessions.length + cloud.length,
      perfectDailies:
          perfectByDay.values.where((n) => n >= 5).length +
          cloud.where((d) => d.correct >= 5).length,
      bestDailyScore: best([
        for (final s in sessions) s.totalScore ?? 0,
        for (final d in cloud) d.score,
      ]),
      bestStreak: computeStreak([...playedKeys, for (final d in cloud) d.dateKey], todayKey).best,
      perfectDailyPuzzles: perfectByCategory,
      challengesSent: sent,
      friendChallengesCompleted: completedFriend,
      nightOwlDailies: sessions.where((s) => isNightOwlHour(localHour(s))).length,
      earlyBirdDailies: sessions.where((s) => isEarlyBirdHour(localHour(s))).length,
    );
  }

  /// Progress of every achievement.
  Future<List<AchievementProgress>> progress(String todayKey) async =>
      evaluateAchievements(await stats(todayKey));

  /// Unlocks every achievement whose condition is met and returns the ones
  /// unlocked by this call (each achievement is returned at most once ever:
  /// the id is the primary key and inserts never overwrite).
  Future<List<Achievement>> unlockEarned({required DateTime nowUtc}) async {
    final progress = await this.progress(dateKeyFor(nowUtc));
    return _db.transaction(() async {
      final before = (await unlocked()).keys.toSet();
      final fresh = newlyUnlocked(progress, before);
      for (final a in fresh) {
        await _db
            .into(_db.achievements)
            .insert(
              AchievementsCompanion.insert(id: a.id, unlockedAt: nowUtc),
              mode: InsertMode.insertOrIgnore,
            );
      }
      return fresh;
    });
  }
}
