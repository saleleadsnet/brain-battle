import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../core/date_keys.dart';
import '../../data/play_repository.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/daily_selection.dart' show dailyCategoryOrder;
import '../../domain/progression.dart';
import '../achievements/achievement_notifier.dart';
import '../results/results_screen.dart' show formatDuration;

/// Everything the Profile screen shows. Daily and Practice numbers are kept
/// apart: only the Daily drives streak and Brain Score.
class ProfileData {
  const ProfileData({
    required this.streak,
    required this.brainScore,
    required this.xp,
    required this.dailiesCompleted,
    required this.bestDailyScore,
    required this.practice,
    required this.achievementsUnlocked,
    required this.achievementsTotal,
  });

  final StreakState streak;
  final BrainScore brainScore;
  final XpSummary xp;
  final int dailiesCompleted;
  final int? bestDailyScore;
  final PracticeStats practice;
  final int achievementsUnlocked;
  final int achievementsTotal;
}

final profileProvider = FutureProvider.autoDispose<ProfileData>((ref) async {
  final key = todayKey();
  final scores = await ref.watch(progressRepositoryProvider).completedScores();
  final plays = ref.watch(playRepositoryProvider);
  final achievements = await ref.watch(achievementsProvider.future);
  final upToToday = {
    for (final e in scores.entries)
      if (e.key.compareTo(key) <= 0) e.key: e.value,
  };
  return ProfileData(
    streak: computeStreak(scores.keys, key),
    brainScore: computeBrainScore(scores, upTo: key),
    xp: XpSummary(
      dailyXp: upToToday.values.fold(0, (s, v) => s + dailyXpForScore(v)),
      practiceXp: await plays.practiceXp(),
    ),
    dailiesCompleted: upToToday.length,
    bestDailyScore: upToToday.isEmpty ? null : upToToday.values.reduce((a, b) => a > b ? a : b),
    practice: await plays.practiceStats(),
    achievementsUnlocked: achievements.where((a) => a.unlocked).length,
    achievementsTotal: achievements.length,
  );
});

/// Level, XP, streak and freezes, Brain Score, achievements and Practice
/// stats (GDD §7).
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Your progress'),
        leading: BackButton(onPressed: () => context.go(Routes.home)),
      ),
      body: ContentFrame(
        child: switch (async) {
          AsyncData(:final value) => _ProfileBody(data: value),
          AsyncError() => StateView.error(
            message: 'Your progress could not be read.',
            onRetry: () => ref.invalidate(profileProvider),
          ),
          _ => const StateView.loading(),
        },
      ),
    );
  }
}

class _ProfileBody extends StatelessWidget {
  const _ProfileBody({required this.data});

  final ProfileData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final xp = data.xp;
    final s = data.streak;
    final brain = data.brainScore;
    final p = data.practice;
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Level ${xp.level}', key: const ValueKey('level'), style: text.headlineSmall),
                const SizedBox(height: Insets.sm),
                Semantics(
                  label:
                      '${xp.total - xp.levelStartXp} of ${xp.nextLevelXp - xp.levelStartXp} '
                      'XP to level ${xp.level + 1}',
                  excludeSemantics: true,
                  child: LinearProgressIndicator(
                    value: xp.levelProgress,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  '${xp.total} XP · ${xp.nextLevelXp - xp.total} XP to level ${xp.level + 1}',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: Insets.xs),
                Text(
                  'Daily ${xp.dailyXp} XP · Practice ${xp.practiceXp} XP. '
                  'Levels are just for fun and never change scores.',
                  style: text.bodySmall,
                ),
              ],
            ),
          ),
        ),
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
                  value: '${s.current} ${s.current == 1 ? 'day' : 'days'}',
                  caption: 'Best ${s.best}',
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
                      ? 'Play a Daily 5'
                      : (brain.provisional ? 'Provisional' : 'Last 7 Dailies'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.lg),
        Card(
          key: const ValueKey('freezes'),
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.ac_unit_rounded, color: c.primary),
                    const SizedBox(width: Insets.sm),
                    Expanded(
                      child: Text(
                        'Streak freezes: ${s.freezes} of $maxFreezes',
                        style: text.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  'You earn a freeze for every $freezeEveryDays Dailies in a row, up to '
                  '$maxFreezes. If you miss a day, a freeze is used automatically and your '
                  'streak carries on. Freezes can\'t be bought.',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: Insets.sm),
                Text(
                  s.freezes >= maxFreezes
                      ? 'You hold the maximum. Use one before you can earn more.'
                      : 'Next freeze in ${s.daysToNextFreeze} '
                            '${s.daysToNextFreeze == 1 ? 'day' : 'days'} of play.',
                  style: text.bodySmall,
                ),
                if (s.freezesUsedOn.isNotEmpty) ...[
                  const SizedBox(height: Insets.xs),
                  Text(
                    'Used for: ${s.freezesUsedOn.map(_dayLabel).join(', ')}',
                    style: text.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.lg),
        Text('Daily 5', style: text.titleMedium),
        const SizedBox(height: Insets.sm),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.calendar_today_rounded,
                  iconColor: c.primary,
                  label: 'Completed',
                  value: '${data.dailiesCompleted}',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.emoji_events_rounded,
                  iconColor: c.accent,
                  label: 'Best score',
                  value: data.bestDailyScore?.toString() ?? '–',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.lg),
        Card(
          child: ListTile(
            key: const ValueKey('open-achievements'),
            leading: Icon(Icons.workspace_premium_rounded, color: c.accent),
            title: const Text('Achievements'),
            subtitle: Text('${data.achievementsUnlocked} of ${data.achievementsTotal} unlocked'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => context.push(Routes.achievements),
          ),
        ),
        const SizedBox(height: Insets.lg),
        Text('Practice', style: text.titleMedium),
        const SizedBox(height: Insets.xs),
        Text('Practice never changes your streak or Brain Score.', style: text.bodySmall),
        const SizedBox(height: Insets.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: p.puzzlesAnswered == 0
                ? Text('No practice yet.', style: text.bodyMedium)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${p.sessionsCompleted} sessions · ${p.puzzlesAnswered} puzzles · '
                        '${p.accuracyPercent}% right first time · '
                        '${formatDuration(p.averageTimeMs)} average',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: Insets.sm),
                      for (final cat in dailyCategoryOrder)
                        if (p.byCategory[cat] case final cs? when cs.answered > 0)
                          _CategoryRow(category: cat, stats: cs),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  static String _dayLabel(String key) {
    final d = parseDateKey(key);
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec', //
    ];
    return '${d.day} ${months[d.month - 1]}';
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.stats});

  final PuzzleCategory category;
  final CategoryPracticeStats stats;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: Insets.xs),
      child: Row(
        children: [
          Icon(categoryIcon(category), size: 20, color: c.category(category)),
          const SizedBox(width: Insets.sm),
          Expanded(child: Text(category.label)),
          Text('${stats.accuracyPercent}% · ${stats.answered}'),
        ],
      ),
    );
  }
}
