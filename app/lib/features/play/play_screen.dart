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
import '../daily/daily_controller.dart' show DailyPhase;
import '../daily/feedback_view.dart';
import '../puzzles/puzzle_view.dart';
import 'play_controller.dart';

/// Plays a Practice session or a friend challenge: intro → play → feedback,
/// then the summary (Practice) or the comparison (challenge).
class PlayScreen extends ConsumerStatefulWidget {
  const PlayScreen({super.key, required this.playId});

  final int playId;

  @override
  ConsumerState<PlayScreen> createState() => _PlayScreenState();
}

class _PlayScreenState extends ConsumerState<PlayScreen> {
  late final AppLifecycleListener _lifecycle;

  PlayController get _controller => ref.read(playControllerProvider(widget.playId).notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onInactive: () => _controller.pause());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  String _exitRoute(PlayState? s) =>
      s?.kind == PlayKind.challenge ? Routes.challenges : Routes.practice;

  Future<void> _confirmExit() async {
    final s = ref.read(playControllerProvider(widget.playId)).value;
    if (s == null || s.phase == DailyPhase.completed) {
      if (mounted) context.go(_exitRoute(s));
      return;
    }
    _controller.pause();
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.isPractice ? 'Leave practice?' : 'Leave the challenge?'),
        content: const Text(
          'Your answers so far are saved and you can continue later. '
          'The timer stays paused while you are away.',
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
      context.go(_exitRoute(s));
    } else {
      _controller.resume();
    }
  }

  void _onCompleted(PlayState s) async {
    if (s.kind == PlayKind.practice) {
      context.go(Routes.practiceSummary(s.playId));
      return;
    }
    final play = await ref.read(playRepositoryProvider).play(s.playId);
    if (!mounted) return;
    final code = play?.challengeCode;
    context.go(code == null ? Routes.challenges : Routes.challenge(code));
  }

  @override
  Widget build(BuildContext context) {
    final provider = playControllerProvider(widget.playId);
    ref.listen(provider, (prev, next) {
      final s = next.value;
      if (s != null &&
          s.phase == DailyPhase.completed &&
          prev?.value?.phase != DailyPhase.completed) {
        _onCompleted(s);
      }
    });
    final async = ref.watch(provider);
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
            tooltip: 'Leave',
            onPressed: _confirmExit,
          ),
          title: s == null ? null : ProgressDots(current: s.index, total: s.puzzles.length),
          actions: [
            if (s != null && s.canHint)
              IconButton(
                key: const ValueKey('hint'),
                icon: const Icon(Icons.lightbulb_outline_rounded),
                tooltip: s.answerPhaseStarted
                    ? 'Hint (no speed bonus)'
                    : 'Hint after the symbols hide',
                onPressed: s.answerPhaseStarted ? _controller.takeHint : null,
              ),
            if (s != null && s.phase == DailyPhase.playing && !s.paused)
              IconButton(
                key: const ValueKey('pause'),
                icon: const Icon(Icons.pause_rounded),
                tooltip: 'Pause',
                onPressed: _controller.pause,
              ),
          ],
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncData(:final value) => _body(value),
            AsyncError(:final error) => StateView.error(
              title: 'Can\'t play this',
              message: error is PlayUnavailable ? error.message : 'Could not load the puzzles.',
              onRetry: () => context.go(_exitRoute(null)),
            ),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }

  Widget _body(PlayState s) {
    final controller = _controller;
    switch (s.phase) {
      case DailyPhase.intro:
        return _PlayIntro(state: s, onStart: controller.startPuzzle);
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
                if (s.hint != null)
                  Padding(
                    padding: const EdgeInsets.only(top: Insets.sm),
                    child: _HintBanner(text: s.hint!.message),
                  ),
                Expanded(
                  child: Visibility(
                    visible: !s.paused,
                    maintainState: true,
                    child: PuzzleView(
                      key: ValueKey('play-${s.index}-${s.attempt}'),
                      puzzle: s.puzzle,
                      paused: s.paused,
                      answerPhaseStarted: s.answerPhaseStarted,
                      onAnswerPhase: controller.beginAnswerPhase,
                      hint: s.hint,
                      onSubmit: (answer) async {
                        await controller.submit(answer);
                        final outcome = ref
                            .read(playControllerProvider(widget.playId))
                            .value
                            ?.lastAttempt;
                        if (outcome == null) return;
                        final fb = ref.read(feedbackServiceProvider);
                        outcome.isFullyCorrect ? fb.correct() : fb.incorrect();
                      },
                    ),
                  ),
                ),
              ],
            ),
            if (s.paused) _PlayPaused(onResume: controller.resume),
          ],
        );
      case DailyPhase.feedback:
        final result = s.lastOutcome!;
        final note = [
          if (result.hintUsed) 'Hint used: no speed bonus.',
          if (s.firstTryPointsKept)
            'Your first try scored higher, so its points count.'
          else if (result.retried)
            'Retry: no speed bonus.',
        ].join(' ');
        return FeedbackView(
          key: ValueKey('feedback-${s.index}-${s.attempt}'),
          puzzle: s.puzzle,
          // The attempt just played, with the points that count for it.
          outcome: (s.lastAttempt ?? result.outcome).withScore(result.outcome.score),
          answer: s.lastAnswer,
          isLast: s.index == s.puzzles.length - 1,
          onNext: controller.next,
          onRetry: s.canRetry ? controller.retry : null,
          note: note.isEmpty ? null : note,
        );
      case DailyPhase.completed:
        return const StateView.loading();
    }
  }
}

class _HintBanner extends StatelessWidget {
  const _HintBanner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      liveRegion: true,
      child: Container(
        key: const ValueKey('hint-banner'),
        padding: const EdgeInsets.all(Insets.md),
        decoration: BoxDecoration(
          color: c.accent.withValues(alpha: 0.18),
          borderRadius: BorderRadius.circular(Radii.chip),
        ),
        child: Row(
          children: [
            Icon(Icons.lightbulb_rounded, color: c.textHigh),
            const SizedBox(width: Insets.sm),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.bodyMedium)),
          ],
        ),
      ),
    );
  }
}

class _PlayIntro extends StatelessWidget {
  const _PlayIntro({required this.state, required this.onStart});

  final PlayState state;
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
    final label = state.isPractice ? 'Practice' : 'Friend challenge';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: Insets.xl),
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
                Text(
                  state.retrying
                      ? 'Retry · puzzle ${state.index + 1} of ${state.puzzles.length}'
                      : '$label · puzzle ${state.index + 1} of ${state.puzzles.length}',
                  style: text.bodyMedium,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: Insets.xs),
                Text(p.category.label, style: text.headlineMedium, textAlign: TextAlign.center),
                const SizedBox(height: Insets.md),
                Text(categoryRule(p.category), style: text.bodyLarge, textAlign: TextAlign.center),
                const SizedBox(height: Insets.lg),
                Text(limit, style: text.bodyMedium, textAlign: TextAlign.center),
                if (state.isPractice && p.category != PuzzleCategory.reaction) ...[
                  const SizedBox(height: Insets.md),
                  Text(
                    'Stuck? Tap the bulb for a hint (that puzzle then gets no speed bonus).',
                    style: text.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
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

class _PlayPaused extends StatelessWidget {
  const _PlayPaused({required this.onResume});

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
