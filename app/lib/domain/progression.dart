import '../core/date_keys.dart';

/// Streak state derived from the set of completed UTC days (GDD §7).
class StreakState {
  const StreakState({required this.current, required this.freezes});

  /// Consecutive completed days, counting today if completed and not broken
  /// by an unplayed today.
  final int current;

  /// Streak freezes held (0–2).
  final int freezes;
}

const int _maxFreezes = 2;
const int _daysPerFreeze = 7;

/// Computes the streak from completed day keys up to [todayKey].
///
/// Rules: +1 per completed UTC day. A missed day (before today) uses a held
/// freeze if any, otherwise resets the streak. One freeze is earned per 7
/// consecutive completed days, at most 2 held. Today not being played yet
/// never breaks the streak. Completed keys after [todayKey] (device clock
/// moved back) are ignored.
StreakState computeStreak(Iterable<String> completedKeys, String todayKey) {
  final completed = completedKeys.where((k) => k.compareTo(todayKey) <= 0).toSet();
  if (completed.isEmpty) return const StreakState(current: 0, freezes: 0);

  final sorted = completed.toList()..sort();
  var day = sorted.first;
  var streak = 0;
  var run = 0;
  var freezes = 0;
  while (day.compareTo(todayKey) <= 0) {
    if (completed.contains(day)) {
      streak++;
      run++;
      if (run % _daysPerFreeze == 0 && freezes < _maxFreezes) freezes++;
    } else if (day != todayKey) {
      if (freezes > 0) {
        freezes--;
      } else {
        streak = 0;
      }
      run = 0;
    }
    day = nextDateKey(day);
  }
  return StreakState(current: streak, freezes: freezes);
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
