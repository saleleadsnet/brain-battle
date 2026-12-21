import 'models/puzzle_category.dart';

/// The v1 achievement set (GDD §7). [id] is stable forever: it is the local
/// primary key and the document id for Phase 3 sync.
enum Achievement {
  firstDaily('first_daily', 'First Daily', 'Finish your first Daily 5.', 1),
  perfect5('perfect_5', 'Perfect 5', 'Get all 5 puzzles of a Daily 5 fully right.', 1),
  speedDemon('speed_demon', 'Speed Demon', 'Score 900 or more in a Daily 5.', 1),
  streak3('streak_3', '3-Day Streak', 'Keep a 3-day Daily streak.', 3),
  streak7('streak_7', '7-Day Streak', 'Keep a 7-day Daily streak.', 7),
  streak30('streak_30', '30-Day Streak', 'Keep a 30-day Daily streak.', 30),
  streak100('streak_100', '100-Day Streak', 'Keep a 100-day Daily streak.', 100),
  masterMemory('master_memory', 'Memory Master', perfectDescription, 10),
  masterNumberLogic('master_number_logic', 'Number Master', perfectDescription, 10),
  masterOddOneOut('master_odd_one_out', 'Odd-One-Out Master', perfectDescription, 10),
  masterLogic('master_logic', 'Logic Master', perfectDescription, 10),
  masterReaction('master_reaction', 'Reaction Master', perfectDescription, 10),
  challenger('challenger', 'Challenger', 'Send a friend challenge.', 1),
  rival('rival', 'Rival', 'Finish a challenge from a friend.', 1),
  nightOwl('night_owl', 'Night Owl', 'Finish a Daily 5 between 10 PM and 4 AM (your time).', 1),
  earlyBird('early_bird', 'Early Bird', 'Finish a Daily 5 between 5 AM and 8 AM (your time).', 1);

  const Achievement(this.id, this.title, this.description, this.target);

  final String id;
  final String title;
  final String description;

  /// Progress needed (1 for one-off achievements).
  final int target;

  static const perfectDescription = '10 perfect puzzles of this category in Daily 5s.';

  static Achievement? tryParse(String id) {
    for (final a in values) {
      if (a.id == id) return a;
    }
    return null;
  }

  /// The Category Master achievement for [category].
  static Achievement masterFor(PuzzleCategory category) => switch (category) {
    PuzzleCategory.memory => masterMemory,
    PuzzleCategory.numberLogic => masterNumberLogic,
    PuzzleCategory.oddOneOut => masterOddOneOut,
    PuzzleCategory.logic => masterLogic,
    PuzzleCategory.reaction => masterReaction,
  };
}

/// Everything achievements are computed from. Built from local history by
/// the repository; pure data so the rules are unit-testable.
class AchievementStats {
  const AchievementStats({
    this.dailiesCompleted = 0,
    this.perfectDailies = 0,
    this.bestDailyScore = 0,
    this.bestStreak = 0,
    this.perfectDailyPuzzles = const {},
    this.challengesSent = 0,
    this.friendChallengesCompleted = 0,
    this.nightOwlDailies = 0,
    this.earlyBirdDailies = 0,
  });

  final int dailiesCompleted;

  /// Daily 5s with 5/5 fully correct.
  final int perfectDailies;
  final int bestDailyScore;
  final int bestStreak;

  /// Fully correct Daily puzzles by category (Practice does not count, so
  /// the achievement rewards coming back every day).
  final Map<PuzzleCategory, int> perfectDailyPuzzles;

  /// Challenges the player created and then shared or copied.
  final int challengesSent;

  /// Challenges received from someone else and played to the end.
  final int friendChallengesCompleted;
  final int nightOwlDailies;
  final int earlyBirdDailies;
}

/// Progress of one achievement.
class AchievementProgress {
  const AchievementProgress(this.achievement, this.current);

  final Achievement achievement;

  /// Progress so far, capped at the target.
  final int current;

  bool get isComplete => current >= achievement.target;
}

/// Progress for every achievement, in [Achievement.values] order.
List<AchievementProgress> evaluateAchievements(AchievementStats s) {
  int capped(Achievement a, int v) => v < a.target ? v : a.target;
  int bool1(bool b) => b ? 1 : 0;
  return [
    for (final a in Achievement.values)
      AchievementProgress(
        a,
        capped(a, switch (a) {
          Achievement.firstDaily => s.dailiesCompleted,
          Achievement.perfect5 => bool1(s.perfectDailies > 0),
          Achievement.speedDemon => bool1(s.bestDailyScore >= 900),
          Achievement.streak3 ||
          Achievement.streak7 ||
          Achievement.streak30 ||
          Achievement.streak100 => s.bestStreak,
          Achievement.masterMemory => s.perfectDailyPuzzles[PuzzleCategory.memory] ?? 0,
          Achievement.masterNumberLogic => s.perfectDailyPuzzles[PuzzleCategory.numberLogic] ?? 0,
          Achievement.masterOddOneOut => s.perfectDailyPuzzles[PuzzleCategory.oddOneOut] ?? 0,
          Achievement.masterLogic => s.perfectDailyPuzzles[PuzzleCategory.logic] ?? 0,
          Achievement.masterReaction => s.perfectDailyPuzzles[PuzzleCategory.reaction] ?? 0,
          Achievement.challenger => s.challengesSent,
          Achievement.rival => s.friendChallengesCompleted,
          Achievement.nightOwl => s.nightOwlDailies,
          Achievement.earlyBird => s.earlyBirdDailies,
        }),
      ),
  ];
}

/// Night Owl window: 22:00–03:59 local time.
bool isNightOwlHour(int localHour) => localHour >= 22 || localHour < 4;

/// Early Bird window: 05:00–07:59 local time.
bool isEarlyBirdHour(int localHour) => localHour >= 5 && localHour < 8;

/// Achievements complete in [progress] that are not in [alreadyUnlocked].
List<Achievement> newlyUnlocked(
  List<AchievementProgress> progress,
  Set<Achievement> alreadyUnlocked,
) => [
  for (final p in progress)
    if (p.isComplete && !alreadyUnlocked.contains(p.achievement)) p.achievement,
];
