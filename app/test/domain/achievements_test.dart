import 'package:brain_battle/domain/achievements.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:flutter_test/flutter_test.dart';

Set<Achievement> complete(AchievementStats s) => {
  for (final p in evaluateAchievements(s))
    if (p.isComplete) p.achievement,
};

void main() {
  test('ids are unique and stable (used as keys and for Phase 3 sync)', () {
    final ids = Achievement.values.map((a) => a.id).toList();
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, [
      'first_daily',
      'perfect_5',
      'speed_demon',
      'streak_3',
      'streak_7',
      'streak_30',
      'streak_100',
      'master_memory',
      'master_number_logic',
      'master_odd_one_out',
      'master_logic',
      'master_reaction',
      'challenger',
      'rival',
      'night_owl',
      'early_bird',
    ]);
    for (final a in Achievement.values) {
      expect(Achievement.tryParse(a.id), a);
    }
    expect(Achievement.tryParse('unknown'), isNull);
  });

  test('nothing is complete for a new player', () {
    expect(complete(const AchievementStats()), isEmpty);
  });

  test('First Daily, Perfect 5 and Speed Demon', () {
    expect(complete(const AchievementStats(dailiesCompleted: 1)), {Achievement.firstDaily});
    expect(
      complete(const AchievementStats(dailiesCompleted: 1, perfectDailies: 1)),
      containsAll([Achievement.perfect5]),
    );
    expect(
      complete(const AchievementStats(bestDailyScore: 899)),
      isNot(contains(Achievement.speedDemon)),
    );
    expect(complete(const AchievementStats(bestDailyScore: 900)), contains(Achievement.speedDemon));
  });

  test('streak achievements use the best streak ever, at 3, 7, 30 and 100', () {
    expect(complete(const AchievementStats(bestStreak: 2)), isEmpty);
    expect(complete(const AchievementStats(bestStreak: 3)), {Achievement.streak3});
    expect(complete(const AchievementStats(bestStreak: 29)), {
      Achievement.streak3,
      Achievement.streak7,
    });
    expect(complete(const AchievementStats(bestStreak: 100)), {
      Achievement.streak3,
      Achievement.streak7,
      Achievement.streak30,
      Achievement.streak100,
    });
  });

  test('progress toward a target is capped at the target', () {
    final p = evaluateAchievements(const AchievementStats(bestStreak: 12));
    expect(p.firstWhere((x) => x.achievement == Achievement.streak30).current, 12);
    expect(p.firstWhere((x) => x.achievement == Achievement.streak7).current, 7);
  });

  test('Category Master needs 10 perfect Daily puzzles of that category', () {
    final s = AchievementStats(
      perfectDailyPuzzles: {PuzzleCategory.memory: 10, PuzzleCategory.logic: 9},
    );
    expect(complete(s), {Achievement.masterMemory});
    for (final c in PuzzleCategory.values) {
      expect(Achievement.masterFor(c).target, 10);
    }
  });

  test('Challenger, Rival, Night Owl and Early Bird', () {
    expect(complete(const AchievementStats(challengesSent: 1)), {Achievement.challenger});
    expect(complete(const AchievementStats(friendChallengesCompleted: 1)), {Achievement.rival});
    expect(complete(const AchievementStats(nightOwlDailies: 1)), {Achievement.nightOwl});
    expect(complete(const AchievementStats(earlyBirdDailies: 1)), {Achievement.earlyBird});
  });

  test('time windows', () {
    expect(
      [
        for (var h = 0; h < 24; h++)
          if (isNightOwlHour(h)) h,
      ],
      [0, 1, 2, 3, 22, 23],
    );
    expect(
      [
        for (var h = 0; h < 24; h++)
          if (isEarlyBirdHour(h)) h,
      ],
      [5, 6, 7],
    );
  });

  test('newlyUnlocked never returns an achievement twice', () {
    final p = evaluateAchievements(const AchievementStats(dailiesCompleted: 1, bestStreak: 3));
    expect(newlyUnlocked(p, {}), {Achievement.firstDaily, Achievement.streak3});
    expect(newlyUnlocked(p, {Achievement.firstDaily}), [Achievement.streak3]);
    expect(newlyUnlocked(p, {Achievement.firstDaily, Achievement.streak3}), isEmpty);
  });
}
