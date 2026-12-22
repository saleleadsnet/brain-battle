import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../data/settings/settings_repository.dart';
import '../../domain/scoring.dart';
import '../account/account_controller.dart';
import '../account/account_section.dart';

final packageInfoProvider = FutureProvider<PackageInfo>((ref) => PackageInfo.fromPlatform());

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ContentFrame(
        child: ListView(
          padding: const EdgeInsets.only(bottom: Insets.xl),
          children: [
            Text('Theme', style: text.titleMedium),
            const SizedBox(height: Insets.md),
            SegmentedButton<ThemePreference>(
              key: const ValueKey('theme-selector'),
              segments: const [
                ButtonSegment(
                  value: ThemePreference.system,
                  label: Text('System'),
                  icon: Icon(Icons.brightness_auto_rounded),
                ),
                ButtonSegment(
                  value: ThemePreference.light,
                  label: Text('Light'),
                  icon: Icon(Icons.light_mode_rounded),
                ),
                ButtonSegment(
                  value: ThemePreference.dark,
                  label: Text('Dark'),
                  icon: Icon(Icons.dark_mode_rounded),
                ),
              ],
              selected: {settings.theme},
              showSelectedIcon: false,
              onSelectionChanged: (v) => controller.update((s) => s.copyWith(theme: v.single)),
            ),
            const SizedBox(height: Insets.xl),
            Text('Feedback', style: text.titleMedium),
            const SizedBox(height: Insets.sm),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    key: const ValueKey('sound'),
                    title: const Text('Sound'),
                    subtitle: const Text('Click on correct answers. Follows silent mode.'),
                    value: settings.sound,
                    onChanged: (v) => controller.update((s) => s.copyWith(sound: v)),
                  ),
                  SwitchListTile(
                    key: const ValueKey('haptics'),
                    title: const Text('Vibration'),
                    subtitle: const Text('Light haptic feedback.'),
                    value: settings.haptics,
                    onChanged: (v) => controller.update((s) => s.copyWith(haptics: v)),
                  ),
                  SwitchListTile(
                    key: const ValueKey('reduced-motion'),
                    title: const Text('Reduced motion'),
                    subtitle: const Text('Turns off animations such as the score count-up.'),
                    value: settings.reducedMotion,
                    onChanged: (v) => controller.update((s) => s.copyWith(reducedMotion: v)),
                  ),
                ],
              ),
            ),
            if (ref.watch(backendProvider).isConfigured) ...[
              const SizedBox(height: Insets.xl),
              const AccountSection(),
            ],
            const SizedBox(height: Insets.xl),
            Text('Help', style: text.titleMedium),
            const SizedBox(height: Insets.sm),
            Card(
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.help_outline_rounded),
                    title: const Text('How to play'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () =>
                        _showHowToPlay(context, online: ref.read(backendProvider).isConfigured),
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline_rounded),
                    title: const Text('About'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showAbout(context, ref),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showHowToPlay(BuildContext context, {required bool online}) {
    final text = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.colors.surface,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (context, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.all(Insets.xl),
          children: [
            Text('How to play', style: text.headlineSmall),
            const SizedBox(height: Insets.lg),
            Text(
              'Every day at 00:00 UTC there is a new Daily 5: one Memory, Number Logic, '
              'Odd One Out, Logical Reasoning and Reaction puzzle. Everyone gets the same five.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: Insets.md),
            Text(
              'Each puzzle is worth up to 200 points: 100 for a correct answer and up to 100 '
              'for speed. Answer within the par time for the full speed bonus. The best possible '
              'day is $maxDailyScore points.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: Insets.md),
            Text(
              'Memory: the display time is not counted. Reaction: your median reaction time over '
              'valid taps counts; taps before the target, or after 1 second, do not.',
              style: text.bodyLarge,
            ),
            const SizedBox(height: Insets.md),
            Text(
              'You can leave at any time. Progress is saved and the timer pauses. '
              'Finish all five on the same UTC day to grow your streak. One streak freeze is '
              'earned every 7 days in a row (up to 2) and used automatically if you miss a day.',
              style: text.bodyLarge,
            ),
            if (online) ...[
              const SizedBox(height: Insets.md),
              Text(
                'With a connection you play the Daily 5 online: everyone gets the same online '
                'puzzles, the server checks each answer and keeps the time, and your score joins '
                'the leaderboard. The clock can\'t be paused then. Offline play has its own '
                'puzzles, counts for your streak and is never ranked.',
                style: text.bodyLarge,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _showAbout(BuildContext context, WidgetRef ref) async {
    final bank = ref.read(puzzleBankProvider).value;
    PackageInfo? info;
    try {
      info = await ref.read(packageInfoProvider.future);
    } catch (_) {
      info = null;
    }
    if (!context.mounted) return;
    showAboutDialog(
      context: context,
      applicationName: 'Brain Battle',
      applicationVersion: info == null ? null : '${info.version} (${info.buildNumber})',
      children: [
        Text('Daily Mind Arena', style: Theme.of(context).textTheme.bodyLarge),
        const SizedBox(height: Insets.md),
        if (info != null) Text('App ID: ${info.packageName}'),
        Text('Puzzle bank: ${bank?.bankVersion ?? '–'} (${bank?.puzzles.length ?? 0} puzzles)'),
        const Text('Scoring version: $scoringVersion'),
      ],
    );
  }
}
