import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../data/progress_repository.dart';
import '../../domain/daily_summary.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/progression.dart';
import '../../domain/scoring.dart';
import '../account/account_controller.dart';
import '../account/sync_controller.dart';
import '../challenges/verified_challenge_screen.dart';
import '../share/result_card.dart';
import '../share/share_sheet.dart';

/// Where a result came from. Only [verified] ones are on the leaderboard.
enum ResultStatus { offline, verifying, verified }

class ResultsData {
  const ResultsData({
    required this.dateKey,
    required this.summary,
    required this.streakNow,
    required this.streakBefore,
    required this.brainScore,
    this.status = ResultStatus.offline,
    this.otherPhone,
  });

  final String dateKey;
  final DailySummary summary;
  final int streakNow;
  final int streakBefore;
  final BrainScore brainScore;
  final ResultStatus status;

  /// Set when the day was played on another phone: only totals are known.
  final ProgressDay? otherPhone;

  int get score => otherPhone?.score ?? summary.totalScore;
}

final resultsProvider = FutureProvider.autoDispose.family<ResultsData, String>((
  ref,
  dateKey,
) async {
  final repo = ref.watch(progressRepositoryProvider);
  final session = await repo.session(dateKey);
  final otherPhone = session == null ? await repo.cloudDay(dateKey) : null;
  if (otherPhone == null && (session == null || !session.isCompleted)) {
    throw StateError('No completed Daily 5 for $dateKey');
  }
  final scores = await repo.completedScores();
  final today = todayKey();
  final withDay = computeStreak(scores.keys, today).current;
  final withoutDay = computeStreak(scores.keys.where((k) => k != dateKey), today).current;
  return ResultsData(
    dateKey: dateKey,
    summary: DailySummary(session?.outcomes ?? const []),
    otherPhone: otherPhone,
    status: otherPhone?.verified ?? session?.verifiedAt != null
        ? ResultStatus.verified
        : session?.awaitsVerification ?? false
        ? ResultStatus.verifying
        : ResultStatus.offline,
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

class _ResultsBody extends ConsumerStatefulWidget {
  const _ResultsBody({required this.data});

  final ResultsData data;

  @override
  ConsumerState<_ResultsBody> createState() => _ResultsBodyState();
}

class _ResultsBodyState extends ConsumerState<_ResultsBody> {
  bool _creating = false;

  ResultsData get data => widget.data;

  Future<void> _challenge() async {
    setState(() => _creating = true);
    await createVerifiedChallenge(context, ref, data.dateKey);
    if (mounted) setState(() => _creating = false);
  }

  Future<void> _verify() async {
    final ok = await ref.read(syncProvider.notifier).sync();
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Still no connection. Your score is safe and is sent later.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final syncing = ref.watch(syncProvider.select((s) => s.running));
    final online = ref.watch(backendProvider).isConfigured;
    final other = data.otherPhone;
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
                    Icon(
                      switch (data.status) {
                        ResultStatus.verified => Icons.verified_rounded,
                        ResultStatus.verifying => Icons.hourglass_top_rounded,
                        ResultStatus.offline => Icons.wifi_off_rounded,
                      },
                      size: 16,
                      color: data.status == ResultStatus.verified ? c.success : c.textMid,
                    ),
                    const SizedBox(width: Insets.xs),
                    Flexible(
                      child: Text(
                        switch (data.status) {
                          ResultStatus.verified => 'Verified result · ${data.dateKey}',
                          ResultStatus.verifying => 'Verifying… · ${data.dateKey}',
                          ResultStatus.offline => 'Offline result · ${data.dateKey}',
                        },
                        key: const ValueKey('result-status'),
                        style: text.bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Insets.md),
                Semantics(
                  label: 'Score ${data.score} out of $maxDailyScore',
                  excludeSemantics: true,
                  child: TweenAnimationBuilder<int>(
                    tween: IntTween(begin: reduceMotion ? data.score : 0, end: data.score),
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
                if (data.status == ResultStatus.verifying) ...[
                  const SizedBox(height: Insets.sm),
                  Text(
                    'All answers are with the server. It confirms the score when you are online.',
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                  TextButton(
                    key: const ValueKey('verify-now'),
                    onPressed: syncing ? null : _verify,
                    child: Text(syncing ? 'Verifying…' : 'Verify now'),
                  ),
                ],
                if (other != null) ...[
                  const SizedBox(height: Insets.sm),
                  Text(
                    'Played on another phone. Only the total is synced.',
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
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
                  value: other != null
                      ? '${other.correct}/5'
                      : '${s.correctCount}/${s.outcomes.length}',
                  caption: other != null ? null : '${s.accuracyPercent}%',
                ),
              ),
              const SizedBox(width: Insets.md),
              Expanded(
                child: StatCard(
                  icon: Icons.timer_outlined,
                  iconColor: c.primary,
                  label: 'Time',
                  value: other != null ? '–' : formatDuration(s.totalTimeMs),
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
        if (other == null) ...[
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
        ],
        const SizedBox(height: Insets.xl),
        if (online && data.status == ResultStatus.verified) ...[
          SecondaryButton(
            key: const ValueKey('challenge-friend'),
            label: _creating ? 'Creating…' : 'Challenge a friend',
            icon: Icons.sports_kabaddi_rounded,
            onPressed: _creating ? null : _challenge,
          ),
          const SizedBox(height: Insets.md),
        ],
        if (online && data.status != ResultStatus.offline) ...[
          SecondaryButton(
            key: const ValueKey('see-leaderboard'),
            label: 'See the leaderboard',
            icon: Icons.leaderboard_rounded,
            onPressed: () => context.push(Routes.leaderboard),
          ),
          const SizedBox(height: Insets.md),
        ],
        SecondaryButton(
          key: const ValueKey('share'),
          label: 'Share result',
          icon: Icons.share_rounded,
          onPressed: () => showResultShare(
            context,
            data: ResultCardData(
              title: 'Daily 5',
              score: data.score,
              correct: other?.correct ?? s.correctCount,
              total: other != null ? 5 : s.outcomes.length,
              streakDays: data.streakNow,
              dateLabel: data.dateKey,
              message: 'Can you beat my Daily 5?',
            ),
            shareText:
                'I scored ${data.score}/$maxDailyScore in the Brain Battle Daily 5 for ${data.dateKey} '
                '(${other?.correct ?? s.correctCount}/${other != null ? 5 : s.outcomes.length} correct, '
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
