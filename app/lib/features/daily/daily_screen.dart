import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../domain/models/puzzle_category.dart';
import '../puzzles/puzzle_view.dart';
import 'daily_controller.dart';
import 'feedback_view.dart';

/// Hosts the whole Daily 5 flow: intro → play → feedback, ×5 → results.
class DailyScreen extends ConsumerStatefulWidget {
  const DailyScreen({super.key});

  @override
  ConsumerState<DailyScreen> createState() => _DailyScreenState();
}

class _DailyScreenState extends ConsumerState<DailyScreen> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Backgrounding pauses the timer and hides the puzzle (GDD §6.2).
    _lifecycle = AppLifecycleListener(
      onInactive: () => ref.read(dailyControllerProvider.notifier).pause(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _confirmExit() async {
    final controller = ref.read(dailyControllerProvider.notifier);
    final s = ref.read(dailyControllerProvider).value;
    if (s == null || s.phase == DailyPhase.completed) {
      if (mounted) context.go(Routes.home);
      return;
    }
    controller.pause();
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave the Daily 5?'),
        content: const Text(
          'Your progress is saved. You can resume from Home today, '
          'and the timer stays paused while you are away.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep playing'),
          ),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Leave')),
        ],
      ),
    );
    if (!mounted) return;
    if (leave ?? false) {
      context.go(Routes.home);
    } else {
      controller.resume();
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(dailyControllerProvider, (prev, next) {
      final s = next.value;
      if (s != null && s.phase == DailyPhase.completed) {
        context.go(Routes.results(s.dateKey));
      }
    });
    final async = ref.watch(dailyControllerProvider);
    final s = async.value;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.close_rounded),
            tooltip: 'Leave Daily 5',
            onPressed: _confirmExit,
          ),
          title: s == null ? null : ProgressDots(current: s.index, total: s.puzzles.length),
          actions: [
            if (s != null && s.phase == DailyPhase.playing && !s.paused)
              IconButton(
                key: const ValueKey('pause'),
                icon: const Icon(Icons.pause_rounded),
                tooltip: 'Pause',
                onPressed: () => ref.read(dailyControllerProvider.notifier).pause(),
              ),
          ],
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(:final value) => _body(value),
            AsyncError(:final error) => StateView.error(
              title: 'Daily 5 unavailable',
              message: error is DailyUnavailable
                  ? error.message
                  : 'Could not load today\'s puzzles.',
              onRetry: error is DailyUnavailable
                  ? null
                  : () => ref.invalidate(dailyControllerProvider),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }

  Widget _body(DailyPlayState s) {
    final controller = ref.read(dailyControllerProvider.notifier);
    switch (s.phase) {
      case DailyPhase.intro:
        return _Intro(state: s, onStart: controller.startPuzzle);
      case DailyPhase.playing:
        final showTimer = s.answerPhaseStarted && s.puzzle.category != PuzzleCategory.reaction;
        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: Insets.sm),
                SizedBox(
                  height: 24,
                  child: showTimer
                      ? PuzzleTimerBar(elapsedMs: s.elapsedMs, limitMs: s.puzzle.timeLimitMs)
                      : null,
                ),
                Expanded(
                  // Kept in the tree while paused so the puzzle keeps its
                  // state, but hidden so it cannot be studied (GDD §6.2).
                  child: Visibility(
                    visible: !s.paused,
                    maintainState: true,
                    child: PuzzleView(
                      key: ValueKey('puzzle-${s.index}'),
                      puzzle: s.puzzle,
                      paused: s.paused,
                      answerPhaseStarted: s.answerPhaseStarted,
                      onAnswerPhase: controller.beginAnswerPhase,
                      onSubmit: (answer) async {
                        await controller.submit(answer);
                        final outcome = ref.read(dailyControllerProvider).value?.lastOutcome;
                        if (outcome == null) return;
                        final fb = ref.read(feedbackServiceProvider);
                        outcome.isFullyCorrect ? fb.correct() : fb.incorrect();
                      },
                    ),
                  ),
                ),
              ],
            ),
            if (s.paused) _PauseOverlay(onResume: controller.resume),
          ],
        );
      case DailyPhase.feedback:
        return FeedbackView(
          key: ValueKey('feedback-${s.index}'),
          puzzle: s.puzzle,
          outcome: s.lastOutcome!,
          answer: s.lastAnswer,
          isLast: s.index == s.puzzles.length - 1,
          onNext: controller.next,
        );
      case DailyPhase.completed:
        return const StateView.loading();
    }
  }
}

class _Intro extends StatelessWidget {
  const _Intro({required this.state, required this.onStart});

  final DailyPlayState state;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final p = state.puzzle;
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final color = c.category(p.category);
    final limit = p.category == PuzzleCategory.reaction
        ? '5 taps · each counts if under 1 second'
        : 'Time limit ${p.timeLimitMs ~/ 1000} s · full speed bonus under ${p.parMs ~/ 1000} s';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: Insets.xl),
                if (state.resumed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: Insets.lg),
                    child: Card(
                      child: ListTile(
                        leading: Icon(Icons.restore_rounded, color: c.primary),
                        title: Text(
                          'Welcome back! Continuing puzzle ${state.index + 1} of 5.',
                          style: text.bodyLarge,
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: 112,
                  height: 112,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(categoryIcon(p.category), size: 56, color: color),
                ),
                const SizedBox(height: Insets.xl),
                Text('Puzzle ${state.index + 1} of 5', style: text.bodyMedium),
                const SizedBox(height: Insets.xs),
                Text(p.category.label, style: text.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: Insets.md),
                Text(categoryRule(p.category), style: text.bodyLarge, textAlign: TextAlign.center),
                const SizedBox(height: Insets.lg),
                Text(limit, style: text.bodyMedium, textAlign: TextAlign.center),
              ],
            ),
          ),
        ),
        PrimaryButton(
          key: const ValueKey('start'),
          label: 'Start',
          onPressed: onStart,
          icon: Icons.play_arrow_rounded,
        ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume});

  final VoidCallback onResume;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Positioned.fill(
      child: ColoredBox(
        color: context.colors.bg,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.pause_circle_rounded, size: 72, color: context.colors.primary),
            const SizedBox(height: Insets.lg),
            Text('Paused', style: text.headlineMedium, textAlign: TextAlign.center),
            const SizedBox(height: Insets.sm),
            Text(
              'The timer is stopped and the puzzle is hidden.',
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Insets.xl),
            PrimaryButton(key: const ValueKey('resume'), label: 'Resume', onPressed: onResume),
          ],
        ),
      ),
    );
  }
}
