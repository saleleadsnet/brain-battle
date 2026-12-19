import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../data/settings/settings_repository.dart';
import 'providers.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class BrainBattleApp extends ConsumerWidget {
  const BrainBattleApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = ref.watch(settingsProvider.select((s) => s.theme));
    final reducedMotion = ref.watch(settingsProvider.select((s) => s.reducedMotion));
    return MaterialApp.router(
      title: 'Brain Battle',
      debugShowCheckedModeBanner: false,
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
