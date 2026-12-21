import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../data/play_repository.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/practice.dart';
import '../results/results_screen.dart' show formatDuration;

/// Everything the Practice screen shows.
class PracticeOverview {
  const PracticeOverview({
    required this.stats,
    required this.history,
    required this.unfinished,
    required this.answeredToday,
  });

  final PracticeStats stats;
  final List<StoredPlay> history;
  final StoredPlay? unfinished;
  final int answeredToday;

  int get xpToday => practiceXpForDay(answeredToday);
}

final practiceOverviewProvider = FutureProvider.autoDispose<PracticeOverview>((ref) async {
  final repo = ref.watch(playRepositoryProvider);
  return PracticeOverview(
    stats: await repo.practiceStats(),
    history: await repo.practiceHistory(limit: 10),
    unfinished: await repo.unfinished(PlayKind.practice),
    answeredToday: await repo.practiceAnsweredOn(todayKey()),
  );
});

/// Random source for picking practice puzzles; tests override it.
final practiceRandomProvider = Provider<Random>((ref) => Random());

/// Starts a Practice session ([category] null = Mixed) and returns its id.
Future<int> startPractice(WidgetRef ref, PuzzleCategory? category) async {
  final bank = await ref.read(practiceBankProvider.future);
  final repo = ref.read(playRepositoryProvider);
  final picked = selectPracticePuzzles(
    bank,
    category: category,
    playCounts: await repo.practicePlayCounts(),
    random: ref.read(practiceRandomProvider),
  );
  final play = await repo.start(
    kind: PlayKind.practice,
    category: category,
    bankVersion: bank.bankVersion,
    puzzleIds: [for (final p in picked) p.id],
    nowUtc: clock.now().toUtc(),
  );
  return play.id;
}

/// Practice: pick a category or Mixed, see stats and history (GDD §1).
class PracticeScreen extends ConsumerWidget {
  const PracticeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(practiceOverviewProvider);
    // After a session this screen is alone on the stack, so the system Back
    // button must go Home itself instead of closing the app.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Practice'),
          leading: BackButton(onPressed: () => context.go(Routes.home)),
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(:final value) => _PracticeBody(data: value),
            AsyncError() => StateView.error(
              message: 'Your practice history could not be read.',
              onRetry: () => ref.invalidate(practiceOverviewProvider),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }
}

class _PracticeBody extends ConsumerStatefulWidget {
  const _PracticeBody({required this.data});

  final PracticeOverview data;

  @override
  ConsumerState<_PracticeBody> createState() => _PracticeBodyState();
}

class _PracticeBodyState extends ConsumerState<_PracticeBody> {
  bool _starting = false;

  Future<void> _start(PuzzleCategory? category) async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final id = await startPractice(ref, category);
      if (mounted) context.go(Routes.play(id));
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Couldn\'t start practice. Try again.')));
      }
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final unfinished = d.unfinished;
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        const SizedBox(height: Insets.sm),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Unlimited practice', style: text.titleLarge),
                const SizedBox(height: Insets.xs),
                Text(
                  'Separate puzzles from the Daily 5. Practice never changes your streak '
                  'or Brain Score. Hints and one retry per puzzle are allowed.',
                  style: text.bodyMedium,
                ),
                const SizedBox(height: Insets.md),
                Text(
                  'Practice XP today: ${d.xpToday}/$practiceXpDailyCap '
                  '($practiceXpPerPuzzle per puzzle)',
                  key: const ValueKey('practice-xp-today'),
                  style: text.labelLarge?.copyWith(color: c.primary),
                ),
              ],
            ),
          ),
        ),
        if (unfinished != null) ...[
          const SizedBox(height: Insets.md),
          Card(
            child: ListTile(
              key: const ValueKey('resume-practice'),
              leading: Icon(Icons.restore_rounded, color: c.primary),
              title: Text(
                'Continue ${unfinished.category?.label ?? 'Mixed'} practice '
                '(${unfinished.currentIndex + 1}/${unfinished.puzzleIds.length})',
              ),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.go(Routes.play(unfinished.id)),
            ),
          ),
        ],
        const SizedBox(height: Insets.lg),
        Text('Choose a practice', style: text.titleMedium),
        const SizedBox(height: Insets.md),
        _ModeTile(
          key: const ValueKey('practice-mixed'),
          icon: Icons.shuffle_rounded,
          color: c.primary,
          title: 'Mixed',
          subtitle: 'One puzzle from each category',
          onTap: _starting ? null : () => _start(null),
        ),
        for (final cat in PuzzleCategory.values)
          _ModeTile(
            key: ValueKey('practice-${cat.id}'),
            icon: categoryIcon(cat),
            color: c.category(cat),
            title: cat.label,
            subtitle: switch (d.stats.byCategory[cat]) {
              final s? when s.answered > 0 =>
                '${s.answered} played · ${s.accuracyPercent}% first-try · '
                    'avg ${formatDuration(s.averageTimeMs)}',
              _ => '5 puzzles · not played yet',
            },
            onTap: _starting ? null : () => _start(cat),
          ),
        const SizedBox(height: Insets.lg),
        Text('Your practice', style: text.titleMedium),
        const SizedBox(height: Insets.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.fitness_center_rounded,
                  iconColor: c.primary,
                  label: 'Sessions',
                  value: '${d.stats.sessionsCompleted}',
                  caption: '${d.stats.puzzlesAnswered} puzzles',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: c.success,
                  label: 'First-try accuracy',
                  value: d.stats.puzzlesAnswered == 0 ? '–' : '${d.stats.accuracyPercent}%',
                  caption: d.stats.puzzlesAnswered == 0
                      ? null
                      : 'avg ${formatDuration(d.stats.averageTimeMs)} each',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.lg),
        if (d.history.isEmpty)
          Text('Finished sessions will appear here.', style: text.bodyMedium)
        else ...[
          Text('Recent sessions', style: text.titleMedium),
          const SizedBox(height: Insets.sm),
          Card(
            child: Column(
              children: [
                for (final p in d.history)
                  ListTile(
                    key: ValueKey('history-${p.id}'),
                    title: Text('${p.category?.label ?? 'Mixed'} · ${p.score} points'),
                    subtitle: Text(
                      '${p.firstTryCorrect}/${p.results.length} first try · '
                      '${formatLocalDate(p.completedAt ?? p.startedAt)}',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => context.go(Routes.practiceSummary(p.id)),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ModeTile extends StatelessWidget {
  const _ModeTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: Insets.sm),
      child: ListTile(
        minTileHeight: 64,
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.14),
          child: Icon(icon, color: color),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.play_arrow_rounded),
        onTap: onTap,
      ),
    );
  }
}

/// `2027-01-07` style date in the device's local time zone.
String formatLocalDate(DateTime utc) {
  final d = utc.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)}';
}
