/// Route paths (ARCHITECTURE §4: typed route constants).
abstract final class Routes {
  static const home = '/';
  static const onboarding = '/onboarding';
  static const daily = '/daily';
  static const settings = '/settings';
  static const resultsPattern = '/results/:dateKey';
  static String results(String dateKey) => '/results/$dateKey';

  // Phase 2
  static const practice = '/practice';
  static const practiceSummaryPattern = '/practice/summary/:id';
  static String practiceSummary(int id) => '/practice/summary/$id';
  static const playPattern = '/play/:id';
  static String play(int id) => '/play/$id';
  static const challenges = '/challenges';
  static const challengePattern = '/challenges/:code';
  static String challenge(String code) => '/challenges/$code';
  static const achievements = '/achievements';
  static const profile = '/profile';

  // Phase 3
  static const dailyOnline = '/daily/online';
  static const leaderboard = '/leaderboard';
  static const verifiedChallengePattern = '/verified/:code';
  static String verifiedChallenge(String code) => '/verified/$code';
  static const verifiedPlayPattern = '/verified/:code/play';
  static String verifiedPlay(String code) => '/verified/$code/play';
}
