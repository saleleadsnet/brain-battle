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
/// unlocks each achievement exactly once. `syncedAt` is left for Phase 3.
class AchievementRepository {
  AchievementRepository(this._db);

  final AppDatabase _db;

  Future<Map<Achievement, DateTime>> unlocked() async {
    final rows = await _db.select(_db.achievements).get();
    return {for (final r in rows) ?Achievement.tryParse(r.id): r.unlockedAt};
  }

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
    int localHour(DailySessionRow s) => (s.completedAt ?? s.startedAt).toLocal().hour;
    return AchievementStats(
      dailiesCompleted: sessions.length,
      perfectDailies: perfectByDay.values.where((n) => n >= 5).length,
      bestDailyScore: sessions.fold(0, (m, s) => (s.totalScore ?? 0) > m ? s.totalScore! : m),
      bestStreak: computeStreak(sessions.map((s) => s.dateKey), todayKey).best,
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
