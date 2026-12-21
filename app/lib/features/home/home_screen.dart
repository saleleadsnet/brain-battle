import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../core/date_keys.dart';
import '../../domain/daily_selection.dart';
import '../account/account_controller.dart';
import 'home_status.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bank = ref.watch(puzzleBankProvider);
    final status = ref.watch(homeStatusProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Brain Battle'),
        actions: [
          IconButton(
            key: const ValueKey('open-profile'),
            icon: const Icon(Icons.person_rounded),
            tooltip: 'Your progress',
            onPressed: () => context.push(Routes.profile),
          ),
          IconButton(
            icon: const Icon(Icons.settings_rounded),
            tooltip: 'Settings',
            onPressed: () => context.push(Routes.settings),
          ),
        ],
      ),
      body: ContentFrame(
        child: switch ((bank, status)) {
          (AsyncError(:final error), _) => StateView.error(
            title: 'Puzzles could not load',
            message: '$error',
            onRetry: () => ref.invalidate(puzzleBankProvider),
          ),
          (_, AsyncError()) => StateView.error(
            message: 'Your progress could not be read.',
            onRetry: () => ref.invalidate(homeStatusProvider),
          ),
          (AsyncData(), AsyncData(:final value)) => _HomeBody(status: value),
          _ => const StateView.loading(),
        },
      ),
    );
  }
}

class _HomeBody extends ConsumerWidget {
  const _HomeBody({required this.status});

  final HomeStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final online = ref.watch(backendProvider).isConfigured;
    final brain = status.brainScore;
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        const SizedBox(height: Insets.sm),
        _HeroCard(status: status),
        const SizedBox(height: Insets.lg),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: c.error,
                  label: 'Streak',
                  value: '${status.streak.current} ${status.streak.current == 1 ? 'day' : 'days'}',
                  caption: status.streak.freezes > 0
                      ? '${status.streak.freezes} freeze${status.streak.freezes == 1 ? '' : 's'} held'
                      : null,
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.psychology_alt_rounded,
                  iconColor: c.primary,
                  label: 'Brain Score',
                  value: brain.value?.toString() ?? '–',
                  caption: brain.value == null
                      ? 'Play to get one'
                      : (brain.provisional ? 'Provisional' : 'Last 7 days'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        Text('More ways to play', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Insets.md),
        Card(
          child: Column(
            children: [
              if (online)
                _NavTile(
                  key: const ValueKey('open-leaderboard'),
                  icon: Icons.leaderboard_rounded,
                  title: 'Leaderboard',
                  subtitle: 'Verified scores of today and this week.',
                  onTap: () => context.push(Routes.leaderboard),
                ),
              _NavTile(
                key: const ValueKey('open-practice'),
                icon: Icons.fitness_center_rounded,
                title: 'Practice',
                subtitle: 'Unlimited puzzles with hints. Never affects your streak.',
                onTap: () => context.push(Routes.practice),
              ),
              _NavTile(
                key: const ValueKey('open-challenges'),
                icon: Icons.sports_kabaddi_rounded,
                title: 'Challenge a friend',
                subtitle: 'Share a code, play the same five puzzles.',
                onTap: () => context.push(Routes.challenges),
              ),
              _NavTile(
                key: const ValueKey('open-achievements'),
                icon: Icons.workspace_premium_rounded,
                title: 'Achievements',
                subtitle: 'Badges for streaks, perfect games and more.',
                onTap: () => context.push(Routes.achievements),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        Text('Today\'s categories', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: Insets.md),
        Wrap(
          spacing: Insets.sm,
          runSpacing: Insets.sm,
          children: [for (final cat in dailyCategoryOrder) CategoryChip(category: cat)],
        ),
        const SizedBox(height: Insets.xl),
        Row(
          children: [
            Icon(
              online ? Icons.verified_rounded : Icons.wifi_off_rounded,
              size: 18,
              color: c.textMid,
            ),
            const SizedBox(width: Insets.sm),
            Expanded(
              child: Text(
                online
                    ? 'With a connection your Daily 5 is checked by the server and ranked. '
                          'No connection? Play offline.'
                    : 'Works fully offline. Results are saved on this device.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeroCard extends ConsumerWidget {
  const _HeroCard({required this.status});

  final HomeStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    // Online first when this build has a server; a Daily that was started
    // offline (or online) continues the same way.
    final online = ref.watch(backendProvider).isConfigured;
    void playOnline() => context.go(Routes.dailyOnline);
    void playOffline() => context.go(Routes.daily);
    final (String headline, String body, Widget action) = switch (status.today) {
      TodayState.notStarted => (
        'Today\'s Daily 5',
        '5 puzzles · about 3–5 minutes · up to 1,000 points',
        PrimaryButton(
          key: const ValueKey('play'),
          label: 'Play',
          icon: Icons.play_arrow_rounded,
          onPressed: online ? playOnline : playOffline,
        ),
      ),
      TodayState.inProgress => (
        'Today\'s Daily 5',
        'You stopped at puzzle ${status.nextIndex + 1} of 5. Your progress is saved.',
        PrimaryButton(
          key: const ValueKey('resume'),
          label: 'Resume ${status.nextIndex + 1}/5',
          icon: Icons.play_arrow_rounded,
          onPressed: status.isOnline ? playOnline : playOffline,
        ),
      ),
      TodayState.completed => (
        'Done ✓ ${status.todayScore ?? 0}',
        'Great work. Come back for new puzzles.',
        SecondaryButton(
          key: const ValueKey('view-results'),
          label: 'View results',
          onPressed: () => context.go(Routes.results(status.dateKey)),
        ),
      ),
      TodayState.clockBehind => (
        'Check your date',
        'Your device date is earlier than a Daily 5 you already played. '
            'Set the correct date and time to play.',
        SecondaryButton(label: 'Check again', onPressed: () => ref.invalidate(homeStatusProvider)),
      ),
    };
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(Insets.xl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.today_rounded, color: c.accent),
                const SizedBox(width: Insets.sm),
                Text(
                  status.dateKey,
                  style: text.bodySmall,
                  semanticsLabel: 'UTC date ${status.dateKey}',
                ),
              ],
            ),
            const SizedBox(height: Insets.md),
            Text(headline, style: text.headlineMedium),
            const SizedBox(height: Insets.sm),
            Text(body, style: text.bodyMedium),
            const SizedBox(height: Insets.lg),
            const _ResetCountdown(),
            const SizedBox(height: Insets.xl),
            action,
          ],
        ),
      ),
    );
  }
}

/// "New puzzles in 07:42:10 (at 5:00 AM)". The reset is 00:00 UTC; the
/// time is shown in the device's local time zone. Refreshes Home when the
/// UTC day changes while the app is open.
class _ResetCountdown extends ConsumerStatefulWidget {
  const _ResetCountdown();

  @override
  ConsumerState<_ResetCountdown> createState() => _ResetCountdownState();
}

class _ResetCountdownState extends ConsumerState<_ResetCountdown> {
  Timer? _timer;
  late String _day;

  @override
  void initState() {
    super.initState();
    _day = dateKeyFor(clock.now());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final day = dateKeyFor(clock.now());
      if (day != _day) {
        _day = day;
        ref.invalidate(homeStatusProvider);
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final reset = nextUtcMidnight(now);
    final left = reset.difference(now);
    String two(int n) => n.toString().padLeft(2, '0');
    final hms = '${two(left.inHours)}:${two(left.inMinutes % 60)}:${two(left.inSeconds % 60)}';
    final local = TimeOfDay.fromDateTime(reset.toLocal()).format(context);
    return Row(
      children: [
        Icon(Icons.schedule_rounded, size: 18, color: context.colors.textMid),
        const SizedBox(width: Insets.sm),
        Expanded(
          child: Text(
            'New puzzles in $hms (at $local your time)',
            style: Theme.of(context).textTheme.bodySmall,
            semanticsLabel:
                'New puzzles in ${left.inHours} hours ${left.inMinutes % 60} minutes, at $local your time',
          ),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: context.colors.primary),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}
