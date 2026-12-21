import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../data/play_repository.dart';
import '../../domain/practice.dart';
import '../../domain/scoring.dart';
import '../results/results_screen.dart' show formatDuration;
import '../share/result_card.dart';
import '../share/share_sheet.dart';
import 'practice_screen.dart';

class PracticeSummaryData {
  const PracticeSummaryData(this.play, this.answeredToday);
  final StoredPlay play;
  final int answeredToday;
}

final practiceSummaryProvider = FutureProvider.autoDispose.family<PracticeSummaryData, int>((
  ref,
  id,
) async {
  final repo = ref.watch(playRepositoryProvider);
  final play = await repo.play(id);
  if (play == null || play.kind != PlayKind.practice || !play.isCompleted) {
    throw StateError('No finished practice session $id');
  }
  return PracticeSummaryData(play, await repo.practiceAnsweredOn(todayKey()));
});

/// Practice summary: score, first-try accuracy, time, per-puzzle results.
class PracticeSummaryScreen extends ConsumerWidget {
  const PracticeSummaryScreen({super.key, required this.playId});

  final int playId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(practiceSummaryProvider(playId));
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.practice);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Practice summary'),
          leading: BackButton(onPressed: () => context.go(Routes.practice)),
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(:final value) => _SummaryBody(data: value),
            AsyncError() => StateView.error(
              message: 'This practice session could not be found.',
              onRetry: () => context.go(Routes.practice),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }
}

class _SummaryBody extends ConsumerStatefulWidget {
  const _SummaryBody({required this.data});

  final PracticeSummaryData data;

  @override
  ConsumerState<_SummaryBody> createState() => _SummaryBodyState();
}

class _SummaryBodyState extends ConsumerState<_SummaryBody> {
  bool _starting = false;

  Future<void> _again() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final id = await startPractice(ref, widget.data.play.category);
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
    final data = widget.data;
    final p = data.play;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final n = p.results.length;
    final maxScore = n * maxPuzzleScore;
    final mode = p.category?.label ?? 'Mixed';
    return ListView(
      padding: const EdgeInsets.only(bottom: Insets.xl),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(Insets.xl),
            child: Column(
              children: [
                Text('$mode practice', style: text.titleMedium),
                const SizedBox(height: Insets.sm),
                Text(
                  '${p.score}',
                  key: const ValueKey('practice-score'),
                  style: text.displaySmall?.copyWith(fontSize: 56),
                  semanticsLabel: 'Score ${p.score} out of $maxScore',
                ),
                Text('out of $maxScore · does not count for the Daily', style: text.bodyMedium),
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
                  label: 'First try',
                  value: '${p.firstTryCorrect}/$n',
                  caption: n == 0 ? null : '${100 * p.firstTryCorrect ~/ n}%',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.timer_outlined,
                  iconColor: c.primary,
                  label: 'Time',
                  value: formatDuration(p.totalTimeMs),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Insets.md),
        Text(
          'Practice XP today: ${practiceXpForDay(data.answeredToday)}/$practiceXpDailyCap',
          style: text.labelLarge?.copyWith(color: c.primary),
        ),
        const SizedBox(height: Insets.lg),
        Text('Puzzles', style: text.titleMedium),
        const SizedBox(height: Insets.sm),
        Card(
          child: Column(
            children: [
              for (final r in p.results)
                ListTile(
                  leading: Icon(
                    categoryIcon(r.outcome.category),
                    color: c.category(r.outcome.category),
                  ),
                  title: Text(r.outcome.category.label),
                  subtitle: Text(
                    [
                      r.firstTryCorrect
                          ? 'Right first time'
                          : (r.outcome.isFullyCorrect ? 'Right on retry' : 'Missed'),
                      if (r.hintUsed) 'hint',
                      if (r.retried) 'retried',
                    ].join(' · '),
                  ),
                  trailing: Text('+${r.outcome.score.total}', style: text.titleMedium),
                ),
            ],
          ),
        ),
        const SizedBox(height: Insets.xl),
        PrimaryButton(
          key: const ValueKey('practice-again'),
          label: 'Practice again',
          icon: Icons.replay_rounded,
          onPressed: _starting ? null : _again,
        ),
        const SizedBox(height: Insets.md),
        SecondaryButton(
          key: const ValueKey('share'),
          label: 'Share result',
          icon: Icons.share_rounded,
          onPressed: () => showResultShare(
            context,
            data: ResultCardData(
              title: 'Practice · $mode',
              score: p.score,
              maxScore: maxScore,
              correct: p.firstTryCorrect,
              total: n,
              dateLabel: formatLocalDate(p.completedAt ?? p.startedAt),
              message: 'Practice round. Your turn!',
            ),
            shareText:
                'I scored ${p.score}/$maxScore in a Brain Battle $mode practice round '
                '(${p.firstTryCorrect}/$n right first time).',
            fileName: 'brain-battle-practice-${p.id}.png',
          ),
        ),
        const SizedBox(height: Insets.md),
        SecondaryButton(label: 'Back to Practice', onPressed: () => context.go(Routes.practice)),
      ],
    );
  }
}
