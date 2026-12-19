import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/daily/daily_screen.dart';
import '../features/home/home_screen.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/results/results_screen.dart';
import '../features/settings/settings_screen.dart';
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
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
