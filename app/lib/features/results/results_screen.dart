import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../domain/daily_summary.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/progression.dart';
import '../../domain/scoring.dart';
import '../share/result_card.dart';
import '../share/share_sheet.dart';

class ResultsData {
  const ResultsData({
    required this.dateKey,
    required this.summary,
    required this.streakNow,
    required this.streakBefore,
    required this.brainScore,
  });

  final String dateKey;
  final DailySummary summary;
  final int streakNow;
  final int streakBefore;
  final BrainScore brainScore;
}

final resultsProvider = FutureProvider.autoDispose.family<ResultsData, String>((
  ref,
  dateKey,
) async {
  final repo = ref.watch(progressRepositoryProvider);
  final session = await repo.session(dateKey);
  if (session == null || !session.isCompleted) {
    throw StateError('No completed Daily 5 for $dateKey');
  }
  final scores = await repo.completedScores();
  final today = todayKey();
  final withDay = computeStreak(scores.keys, today).current;
  final withoutDay = computeStreak(scores.keys.where((k) => k != dateKey), today).current;
  return ResultsData(
    dateKey: dateKey,
    summary: DailySummary(session.outcomes),
    streakNow: withDay,
    streakBefore: withoutDay,
    brainScore: computeBrainScore(scores, upTo: today),
  );
});

/// Score, accuracy, time and per-category breakdown (UI_UX_SPEC §4).
class ResultsScreen extends ConsumerWidget {
  const ResultsScreen({super.key, required this.dateKey});

  final String dateKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(resultsProvider(dateKey));
    // Results replace the Daily 5 screen, so system Back goes Home.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: Scaffold(
        appBar: AppBar(automaticallyImplyLeading: false, title: const Text('Results')),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(:final value) => _ResultsBody(data: value),
            AsyncError() => StateView.error(
              message: 'These results could not be found.',
              onRetry: () => context.go(Routes.home),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }
}

class _ResultsBody extends StatelessWidget {
  const _ResultsBody({required this.data});

  final ResultsData data;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final s = data.summary;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final streakDelta = data.streakNow - data.streakBefore;
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.xl),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off_rounded, size: 16, color: c.textMid),
                    const SizedBox(width: Insets.xs),
                    Flexible(
                      child: Text('Offline result · ${data.dateKey}', style: text.bodySmall),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.md),
                Semantics(
                  label: 'Score ${s.totalScore} out of $maxDailyScore',
                  excludeSemantics: true,
                  child: TweenAnimationBuilder<int>(
                    tween: IntTween(begin: reduceMotion ? s.totalScore : 0, end: s.totalScore),
                    duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 900),
                    curve: Curves.easeOut,
                    builder: (context, value, _) => Text(
                      '$value',
                      key: const ValueKey('total-score'),
                      style: text.displaySmall?.copyWith(fontSize: 56),
                    ),
                  ),
                ),
                Text('out of $maxDailyScore', style: text.bodyMedium),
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
                  icon: Icons.check_circle_outline_rounded,
                  iconColor: c.success,
                  label: 'Accuracy',
                  value: '${s.correctCount}/${s.outcomes.length}',
                  caption: '${s.accuracyPercent}%',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.timer_outlined,
                  iconColor: c.primary,
                  label: 'Time',
                  value: formatDuration(s.totalTimeMs),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.local_fire_department_rounded,
                  iconColor: c.error,
                  label: 'Streak',
                  value: '${data.streakNow} ${data.streakNow == 1 ? 'day' : 'days'}',
                  caption: streakDelta > 0 ? '+$streakDelta today' : null,
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.psychology_alt_rounded,
                  iconColor: c.primary,
                  label: 'Brain Score',
                  value: data.brainScore.value?.toString() ?? '–',
                  caption: data.brainScore.provisional ? 'Provisional' : 'Last 7 days',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        Text('By category', style: text.titleMedium),
        const SizedBox(height: Insets.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.lg),
            child: Column(
              children: [
                for (final o in s.outcomes)
                  _CategoryBar(
                    category: o.category,
                    score: o.score.total,
                    correct: o.isFullyCorrect,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Insets.xl),
        SecondaryButton(
          key: const ValueKey('share'),
          label: 'Share result',
          icon: Icons.share_rounded,
          onPressed: () => showResultShare(
            context,
            data: ResultCardData(
              title: 'Daily 5',
              score: s.totalScore,
              correct: s.correctCount,
              total: s.outcomes.length,
              streakDays: data.streakNow,
              dateLabel: data.dateKey,
              message: 'Can you beat my Daily 5?',
            ),
            shareText:
                'I scored ${s.totalScore}/$maxDailyScore in the Brain Battle Daily 5 for ${data.dateKey} '
                '(${s.correctCount}/${s.outcomes.length} correct, '
                '${data.streakNow}-day streak). Can you beat it?',
            fileName: 'brain-battle-daily-${data.dateKey}.png',
          ),
        ),
        const SizedBox(height: Insets.md),
        PrimaryButton(
          key: const ValueKey('home'),
          label: 'Home',
          icon: Icons.home_rounded,
          onPressed: () => context.go(Routes.home),
        ),
      ],
    );
  }
}

class _CategoryBar extends StatelessWidget {
  const _CategoryBar({required this.category, required this.score, required this.correct});

  final PuzzleCategory category;
  final int score;
  final bool correct;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final color = c.category(category);
    return Semantics(
      label:
          '${category.label}: $score of $maxPuzzleScore points, ${correct ? 'correct' : 'not fully correct'}',
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: Insets.sm),
        child: Column(
          children: [
            Row(
              children: [
                Icon(categoryIcon(category), color: color, size: 20),
                const SizedBox(width: Insets.sm),
                Expanded(child: Text(category.label, style: text.labelLarge)),
                Icon(
                  correct ? Icons.check_rounded : Icons.close_rounded,
                  size: 18,
                  color: correct ? c.success : c.error,
                ),
                const SizedBox(width: Insets.xs),
                Text('$score', style: text.labelLarge),
              ],
            ),
            const SizedBox(height: Insets.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: score / maxPuzzleScore,
                minHeight: 8,
                color: color,
                backgroundColor: c.surfaceHigh,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// "1m 42s" / "48s".
String formatDuration(int ms) {
  final totalSeconds = (ms / 1000).round();
  final m = totalSeconds ~/ 60;
  final s = totalSeconds % 60;
  return m == 0 ? '${s}s' : '${m}m ${s}s';
}
