import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/app.dart';
import 'app/providers.dart';
import 'features/achievements/achievement_notifier.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Crash reporting arrives in Phase 4; until then errors go to the debug
  // log only. No personal data is logged.
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Uncaught error: $error\n$stack');
    return true;
  };

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();

  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  // Silently unlock anything already earned (e.g. after updating from
  // Phase 1) so old play doesn't trigger a burst of banners later.
  try {
    await container.read(achievementNotifierProvider.notifier).check(announce: false);
  } on Object catch (e) {
    debugPrint('Achievement start-up check failed: $e');
  }

  runApp(UncontrolledProviderScope(container: container, child: const BrainBattleApp()));
}
