import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/settings/settings_repository.dart';
import '../features/achievements/achievement_notifier.dart';
import 'providers.dart';
import 'router.dart';
import 'routes.dart';
import 'theme/app_theme.dart';

/// Shows achievement banners above whatever screen is open.
final appMessengerKey = GlobalKey<ScaffoldMessengerState>();

class BrainBattleApp extends ConsumerWidget {
  const BrainBattleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    final reducedMotion = ref.watch(settingsProvider.select((s) => s.reducedMotion));
    ref.listen(achievementNotifierProvider, (_, unlocked) {
      if (unlocked.isEmpty) return;
      final messenger = appMessengerKey.currentState;
      if (messenger != null) {
        for (final a in unlocked) {
          messenger.showSnackBar(
            SnackBar(
              content: Text('Achievement unlocked: ${a.title}'),
              // A SnackBar with an action stays until dismissed by default.
              persist: false,
              action: SnackBarAction(
                label: 'View',
                onPressed: () => ref.read(routerProvider).push(Routes.achievements),
              ),
            ),
          );
        }
      }
      ref.read(achievementNotifierProvider.notifier).clear();
    });
    return MaterialApp.router(
      title: 'Brain Battle',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: appMessengerKey,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (theme) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      },
      // The in-app Reduced Motion toggle behaves like the system setting.
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(disableAnimations: media.disableAnimations || reducedMotion),
          child: child!,
        );
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
