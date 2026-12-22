import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../features/achievements/achievements_screen.dart';
import '../features/challenges/challenges_screen.dart';
import '../features/daily/daily_screen.dart';
import '../features/challenges/verified_challenge_screen.dart';
import '../features/home/home_screen.dart';
import '../features/leaderboard/leaderboard_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/online/online_play_screen.dart';
import '../features/play/play_screen.dart';
import '../features/practice/practice_screen.dart';
import '../features/practice/practice_summary_screen.dart';
import '../features/profile/profile_screen.dart';
import '../features/results/results_screen.dart';
import '../features/settings/settings_screen.dart';
import '../services/backend/online_models.dart';
import 'providers.dart';
import 'routes.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: Routes.home,
    redirect: (context, state) {
      final seen = ref.read(settingsProvider).onboardingSeen;
      if (!seen && state.matchedLocation != Routes.onboarding) return Routes.onboarding;
      return null;
    },
    routes: [
      GoRoute(path: Routes.home, builder: (_, _) => const HomeScreen()),
      GoRoute(path: Routes.onboarding, builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: Routes.daily, builder: (_, _) => const DailyScreen()),
      GoRoute(path: Routes.settings, builder: (_, _) => const SettingsScreen()),
      GoRoute(
        path: Routes.resultsPattern,
        builder: (_, state) => ResultsScreen(dateKey: state.pathParameters['dateKey']!),
      ),
      GoRoute(path: Routes.practice, builder: (_, _) => const PracticeScreen()),
      GoRoute(
        path: Routes.practiceSummaryPattern,
        builder: (_, state) => _withId(state, (id) => PracticeSummaryScreen(playId: id)),
      ),
      GoRoute(
        path: Routes.playPattern,
        builder: (_, state) => _withId(state, (id) => PlayScreen(playId: id)),
      ),
      GoRoute(path: Routes.challenges, builder: (_, _) => const ChallengesScreen()),
      GoRoute(
        path: Routes.challengePattern,
        builder: (_, state) => ChallengeDetailScreen(code: state.pathParameters['code']!),
      ),
      GoRoute(path: Routes.achievements, builder: (_, _) => const AchievementsScreen()),
      GoRoute(path: Routes.profile, builder: (_, _) => const ProfileScreen()),
      GoRoute(path: Routes.dailyOnline, builder: (_, _) => const OnlinePlayScreen()),
      GoRoute(path: Routes.leaderboard, builder: (_, _) => const LeaderboardScreen()),
      GoRoute(
        path: Routes.verifiedPlayPattern,
        builder: (_, state) => _withCode(state, (code) => OnlinePlayScreen(code: code)),
      ),
      GoRoute(
        path: Routes.verifiedChallengePattern,
        builder: (_, state) => _withCode(state, (code) => VerifiedChallengeScreen(code: code)),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});

/// Builds a screen for a verified challenge code; a malformed one goes home.
Widget _withCode(GoRouterState state, Widget Function(String code) build) {
  final code = parseVerifiedCode(state.pathParameters['code'] ?? '');
  return code == null ? const HomeScreen() : build(code);
}

/// Builds a screen for a numeric `:id`; a malformed id goes back home.
Widget _withId(GoRouterState state, Widget Function(int id) build) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null ? const HomeScreen() : build(id);
}
