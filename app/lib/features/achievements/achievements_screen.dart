import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../domain/achievements.dart';
import '../practice/practice_screen.dart' show formatLocalDate;
import 'achievement_notifier.dart';

IconData achievementIcon(Achievement a) => switch (a) {
  Achievement.firstDaily => Icons.flag_rounded,
  Achievement.perfect5 => Icons.star_rounded,
  Achievement.speedDemon => Icons.bolt_rounded,
  Achievement.streak3 ||
  Achievement.streak7 ||
  Achievement.streak30 ||
  Achievement.streak100 => Icons.local_fire_department_rounded,
  Achievement.masterMemory ||
  Achievement.masterNumberLogic ||
  Achievement.masterOddOneOut ||
  Achievement.masterLogic ||
  Achievement.masterReaction => Icons.workspace_premium_rounded,
  Achievement.challenger => Icons.send_rounded,
  Achievement.rival => Icons.sports_kabaddi_rounded,
  Achievement.nightOwl => Icons.nightlight_round,
  Achievement.earlyBird => Icons.wb_twilight_rounded,
};

/// All achievements: unlocked ones with their date, locked ones with
/// progress toward the target.
class AchievementsScreen extends ConsumerWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(achievementsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Achievements'),
        leading: BackButton(
          onPressed: () => context.canPop() ? context.pop() : context.go(Routes.home),
        ),
      ),
      body: ContentFrame(
        child: switch (async) {
          AsyncData(:final value) => _AchievementList(items: value),
          AsyncError() => StateView.error(
            message: 'Achievements could not be loaded.',
            onRetry: () => ref.invalidate(achievementsProvider),
          ),
          _ => const StateView.loading(),
        },
      ),
    );
  }
}

class _AchievementList extends StatelessWidget {
  const _AchievementList({required this.items});

  final List<AchievementView> items;

  @override
  Widget build(BuildContext context) {
    final unlocked = items.where((i) => i.unlocked).length;
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Text(
          '$unlocked of ${items.length} unlocked',
          key: const ValueKey('achievement-count'),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: Insets.md),
        for (final i in items) AchievementTile(item: i),
      ],
    );
  }
}

class AchievementTile extends StatelessWidget {
  const AchievementTile({super.key, required this.item});

  final AchievementView item;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final a = item.achievement;
    final current = item.progress.current;
    final status = item.unlocked
        ? 'Unlocked ${formatLocalDate(item.unlockedAt!)}'
        : (a.target > 1 ? '$current of ${a.target}' : 'Locked');
    return Card(
      key: ValueKey('achievement-${a.id}'),
      child: Semantics(
        container: true,
        label: '${a.title}. ${a.description} $status.',
        excludeSemantics: true,
        child: Padding(
          padding: const EdgeInsets.all(Insets.lg),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: item.unlocked ? c.primary : c.surfaceHigh,
                child: Icon(
                  item.unlocked ? achievementIcon(a) : Icons.lock_outline_rounded,
                  color: item.unlocked ? c.onPrimary : c.textMid,
                ),
              ),
              const SizedBox(width: Insets.lg),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.title, style: text.titleMedium),
                    Text(a.description, style: text.bodyMedium),
                    const SizedBox(height: Insets.xs),
                    if (!item.unlocked && a.target > 1) ...[
                      LinearProgressIndicator(
                        value: current / a.target,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                      ),
                      const SizedBox(height: Insets.xs),
                    ],
                    Text(status, style: text.bodySmall),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
