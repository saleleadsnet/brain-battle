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
    this.isOnline = false,
  });

  final String dateKey;
  final TodayState today;

  /// Next puzzle index when in progress (0-based).
  final int nextIndex;
  final int? todayScore;

  /// Today's Daily 5 was started online (scored by the server).
  final bool isOnline;
  final StreakState streak;
  final BrainScore brainScore;
}

final homeStatusProvider = FutureProvider.autoDispose<HomeStatus>((ref) async {
  final repo = ref.watch(progressRepositoryProvider);
  final key = todayKey();
  final scores = await repo.completedScores();
  final session = await repo.session(key);
  final highest = await repo.latestPlayedDay();

  final TodayState state;
  // A score without a session: today's Daily was played on another phone.
  if ((session?.isCompleted ?? false) || (session == null && scores.containsKey(key))) {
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
    todayScore: session?.totalScore ?? scores[key],
    isOnline: session?.isVerified ?? false,
    streak: computeStreak(scores.keys, key),
    brainScore: computeBrainScore(scores, upTo: key),
  );
});
