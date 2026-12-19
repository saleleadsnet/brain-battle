import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../domain/progression.dart';

enum TodayState { notStarted, inProgress, completed, clockBehind }

/// Everything the Home screen shows, derived from local storage.
class HomeStatus {
  const HomeStatus({
    required this.dateKey,
    required this.today,
    required this.nextIndex,
    required this.todayScore,
    required this.streak,
    required this.brainScore,
  });

  final String dateKey;
  final TodayState today;

  /// Next puzzle index when in progress (0-based).
  final int nextIndex;
  final int? todayScore;
  final StreakState streak;
  final BrainScore brainScore;
}

final homeStatusProvider = FutureProvider.autoDispose<HomeStatus>((ref) async {
  final repo = ref.watch(progressRepositoryProvider);
  final key = todayKey();
  final scores = await repo.completedScores();
  final session = await repo.session(key);
  final highest = scores.keys.isEmpty ? null : (scores.keys.toList()..sort()).last;

  final TodayState state;
  if (session?.isCompleted ?? false) {
    state = TodayState.completed;
  } else if (isClockBehind(key, highest)) {
    state = TodayState.clockBehind;
  } else if (session != null) {
    state = TodayState.inProgress;
  } else {
    state = TodayState.notStarted;
  }

  return HomeStatus(
    dateKey: key,
    today: state,
    nextIndex: session?.currentIndex ?? 0,
    todayScore: session?.totalScore,
    streak: computeStreak(scores.keys, key),
    brainScore: computeBrainScore(scores, upTo: key),
  );
});
