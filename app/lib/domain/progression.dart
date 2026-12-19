import '../core/date_keys.dart';

/// Streak state derived from the set of completed UTC days (GDD §7).
class StreakState {
  const StreakState({
    required this.current,
    required this.freezes,
    this.best = 0,
    this.daysToNextFreeze = freezeEveryDays,
    this.freezesUsedOn = const [],
  });

  /// Consecutive completed days, counting today if completed and not broken
  /// by an unplayed today.
  final int current;

  /// Streak freezes held (0–2).
  final int freezes;

  /// Longest streak ever reached (≥ [current]).
  final int best;

  /// Completed days still needed for the next freeze (1–7). When 2 freezes
  /// are held no more are earned, but the count still runs.
  final int daysToNextFreeze;

  /// Missed days that a freeze covered, oldest first.
  final List<String> freezesUsedOn;
}

/// Maximum freezes held at once (GDD §7).
const int maxFreezes = 2;

/// One freeze is earned per this many consecutive completed days.
const int freezeEveryDays = 7;

/// Computes the streak from completed day keys up to [todayKey].
///
/// Rules: +1 per completed UTC day. A missed day (before today) uses a held
/// freeze if any, otherwise resets the streak. One freeze is earned per 7
/// consecutive completed days, at most 2 held. Today not being played yet
/// never breaks the streak. Completed keys after [todayKey] (device clock
/// moved back) are ignored. Freezes cannot be bought or earned any other way.
StreakState computeStreak(Iterable<String> completedKeys, String todayKey) {
  final completed = completedKeys.where((k) => k.compareTo(todayKey) <= 0).toSet();
  if (completed.isEmpty) return const StreakState(current: 0, freezes: 0);

  final sorted = completed.toList()..sort();
  var day = sorted.first;
  var streak = 0;
  var best = 0;
  var run = 0;
  var freezes = 0;
  final used = <String>[];
  while (day.compareTo(todayKey) <= 0) {
    if (completed.contains(day)) {
      streak++;
      run++;
      if (streak > best) best = streak;
      if (run % freezeEveryDays == 0 && freezes < maxFreezes) freezes++;
    } else if (day != todayKey) {
      if (freezes > 0) {
        freezes--;
        used.add(day);
      } else {
        streak = 0;
      }
      run = 0;
    }
    day = nextDateKey(day);
  }
  return StreakState(
    current: streak,
    freezes: freezes,
    best: best,
    daysToNextFreeze: freezeEveryDays - run % freezeEveryDays,
    freezesUsedOn: used,
  );
}

/// Brain Score: floor of the mean of the last 7 completed daily scores.
class BrainScore {
  const BrainScore({required this.value, required this.provisional});

  final int? value;

  /// True until 3 dailies are completed.
  final bool provisional;
}

/// [scoresByDay] maps completed day keys to Daily 5 scores. With [upTo],
/// days after it (device clock moved back) are ignored, like the streak.
BrainScore computeBrainScore(Map<String, int> scoresByDay, {String? upTo}) {
  if (upTo != null) {
    scoresByDay = {
      for (final e in scoresByDay.entries)
        if (e.key.compareTo(upTo) <= 0) e.key: e.value,
    };
  }
  if (scoresByDay.isEmpty) return const BrainScore(value: null, provisional: true);
  final keys = scoresByDay.keys.toList()..sort();
  final last = keys.reversed.take(7).map((k) => scoresByDay[k]!).toList();
  final mean = last.fold(0, (a, b) => a + b) ~/ last.length;
  return BrainScore(value: mean, provisional: scoresByDay.length < 3);
}

/// True if the device date is earlier than a day already completed, which
/// means the clock was moved back (GDD §6.3). No new daily may start then.
bool isClockBehind(String todayKey, String? highestCompletedKey) =>
    highestCompletedKey != null && todayKey.compareTo(highestCompletedKey) < 0;

/// XP needed to reach [level] (GDD §7: level n requires 50·n·(n+1) XP).
int xpForLevel(int level) => 50 * level * (level + 1);

/// The level for [xp] total XP: the largest n with 50·n·(n+1) ≤ xp, so a new
/// player is level 0 and reaches level 1 at 100 XP.
int levelForXp(int xp) {
  var n = 0;
  while (xpForLevel(n + 1) <= xp) {
    n++;
  }
  return n;
}

/// Daily XP for one completed Daily 5 (GDD §7: score ÷ 10).
int dailyXpForScore(int score) => score ~/ 10;

/// XP and level, with Daily and Practice kept separate.
class XpSummary {
  const XpSummary({required this.dailyXp, required this.practiceXp});

  final int dailyXp;
  final int practiceXp;

  int get total => dailyXp + practiceXp;
  int get level => levelForXp(total);
  int get levelStartXp => xpForLevel(level);
  int get nextLevelXp => xpForLevel(level + 1);

  /// Progress within the current level, 0.0–1.0.
  double get levelProgress => (total - levelStartXp) / (nextLevelXp - levelStartXp);
}
