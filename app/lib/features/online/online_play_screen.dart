import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/routes.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../domain/models/puzzle_category.dart';
import '../../services/backend/backend.dart';
import '../daily/feedback_view.dart';
import '../puzzles/puzzle_intro.dart';
import '../puzzles/puzzle_view.dart';
import 'online_play_controller.dart';

/// Plays a set the server scores: today's Daily 5, or the set of a verified
/// challenge when [code] is given.
class OnlinePlayScreen extends ConsumerStatefulWidget {
  const OnlinePlayScreen({super.key, this.code});

  final String? code;

  @override
  ConsumerState<OnlinePlayScreen> createState() => _OnlinePlayScreenState();
}

class _OnlinePlayScreenState extends ConsumerState<OnlinePlayScreen> {
  late final AppLifecycleListener _lifecycle;

  bool get _daily => widget.code == null;
  OnlinePlayController get _controller => ref.read(onlinePlayProvider(widget.code).notifier);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onInactive: () => _controller.hide(),
      onResume: () => _controller.show(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _leave() => context.go(_daily ? Routes.home : Routes.verifiedChallenge(widget.code!));

  Future<bool> _ask(String title, String message, String stay, String go) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(title),
          content: Text(message),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(stay)),
            TextButton(
              key: const ValueKey('confirm'),
              onPressed: () => Navigator.pop(context, true),
              child: Text(go),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _confirmExit() async {
    final s = ref.read(onlinePlayProvider(widget.code)).value;
    if (s == null || s.phase == OnlinePhase.completed) return _leave();
    final clockRuns = s.phase == OnlinePhase.playing || s.clockRunning;
    _controller.hide();
    final leave = await _ask(
      _daily ? 'Leave the Daily 5?' : 'Leave the challenge?',
      clockRuns
          ? 'Your answers so far are saved. The clock of this puzzle keeps running on the server '
                'while you are away.'
          : 'Your answers so far are saved. You can continue where you stopped.',
      'Keep playing',
      'Leave',
    );
    if (!mounted) return;
    leave ? _leave() : _controller.show();
  }

  Future<void> _playOffline() async {
    final started = ref.read(onlinePlayProvider(widget.code)).value?.outcomes.isNotEmpty ?? false;
    if (started &&
        !await _ask(
          'Start again offline?',
          'You get five other puzzles from the start, and today\'s result will not be on the '
              'leaderboard.',
          'Keep trying',
          'Play offline',
        )) {
      return;
    }
    if (!mounted) return;
    await _controller.switchToOffline();
    if (mounted) context.go(Routes.daily);
  }

  @override
  Widget build(BuildContext context) {
    final provider = onlinePlayProvider(widget.code);
    ref.listen(provider, (prev, next) {
      final s = next.value;
      if (s?.phase == OnlinePhase.feedback && prev?.value?.phase == OnlinePhase.sending) {
        final fb = ref.read(feedbackServiceProvider);
        s!.outcomes.last.isFullyCorrect ? fb.correct() : fb.incorrect();
      }
      if (s == null || s.phase != OnlinePhase.completed) return;
      if (prev?.value?.phase == OnlinePhase.completed) return;
      context.go(
        _daily ? Routes.results(s.attempt.dateKey) : Routes.verifiedChallenge(widget.code!),
      );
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
          title: s == null || async.hasError
              ? null
              : ProgressDots(current: s.index, total: s.total),
        ),
        body: ContentFrame(
          child: switch (async) {
            AsyncValue(isLoading: true, hasError: true) ||
            AsyncValue(isLoading: true, hasValue: false) => _Waiting(
              message: _daily ? 'Connecting to today\'s Daily 5…' : 'Opening the challenge…',
            ),
            AsyncValue(:final error?) => _problem(
              error is BackendException ? error : const BackendException('unsupported'),
              () => ref.invalidate(provider),
            ),
            AsyncValue(:final value?) => _body(value),
            _ => const StateView.loading(),
          },
        ),
      ),
    );
  }

  Widget _problem(BackendException e, VoidCallback retry) {
    // Everything but a finished or offline-started day can be played offline.
    final canPlayOffline = _daily && e.reason != BackendException.startedOffline;
    final text = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(
              e.isOffline ? Icons.wifi_off_rounded : Icons.error_outline_rounded,
              size: 48,
              color: context.colors.error,
            ),
            const SizedBox(height: Insets.lg),
            Text(
              e.isOffline ? 'You are offline' : 'Online play is not possible right now',
              style: text.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Insets.sm),
            Text(
              e.reason == 'unsupported'
                  ? 'Today\'s online puzzles need a newer version of Brain Battle.'
                  : e.message,
              style: text.bodyMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: Insets.xl),
            PrimaryButton(
              key: const ValueKey('retry'),
              label: 'Try again',
              icon: Icons.refresh_rounded,
              onPressed: retry,
            ),
            if (canPlayOffline) ...[
              const SizedBox(height: Insets.md),
              SecondaryButton(
                key: const ValueKey('play-offline'),
                label: 'Play offline instead',
                onPressed: _playOffline,
              ),
              const SizedBox(height: Insets.sm),
              Text(
                'Offline results keep your streak but are not verified or ranked.',
                style: text.bodySmall,
                textAlign: TextAlign.center,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _body(OnlinePlayState s) {
    final controller = _controller;
    if (s.connectionLost) {
      return _problem(const BackendException(BackendException.offline), controller.retry);
    }
    switch (s.phase) {
      case OnlinePhase.intro || OnlinePhase.opening:
        return PuzzleIntroView(
          category: s.category,
          progress: 'Puzzle ${s.index + 1} of ${s.total}',
          limitText: 'The clock starts when you tap Start and can\'t be paused.',
          banner: s.clockRunning
              ? 'You already opened this puzzle. Its clock is running!'
              : s.resumed
              ? 'Welcome back! Continuing puzzle ${s.index + 1} of ${s.total}.'
              : null,
          bannerIcon: s.clockRunning ? Icons.timer_rounded : Icons.restore_rounded,
          footnote: _daily
              ? 'Verified play: the server checks every answer.'
              : 'Verified challenge: the server checks every answer.',
          onStart: s.phase == OnlinePhase.intro ? controller.startPuzzle : null,
        );
      case OnlinePhase.playing || OnlinePhase.sending:
        final puzzle = s.puzzle!;
        final sending = s.phase == OnlinePhase.sending;
        final showTimer = s.answerPhaseStarted && puzzle.category != PuzzleCategory.reaction;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: Insets.sm),
            SizedBox(
              height: 24,
              child: sending
                  ? const Align(child: LinearProgressIndicator(semanticsLabel: 'Checking'))
                  : showTimer
                  ? PuzzleTimerBar(elapsedMs: s.elapsedMs, limitMs: puzzle.timeLimitMs)
                  : null,
            ),
            Expanded(
              child: Visibility(
                // Hidden in the background and app switcher.
                visible: !s.paused,
                maintainState: true,
                child: IgnorePointer(
                  ignoring: sending,
                  child: PuzzleView(
                    key: ValueKey('puzzle-${s.index}'),
                    puzzle: puzzle,
                    paused: s.paused || sending,
                    answerPhaseStarted: s.answerPhaseStarted,
                    onAnswerPhase: controller.beginAnswerPhase,
                    onSubmit: controller.submit,
                  ),
                ),
              ),
            ),
          ],
        );
      case OnlinePhase.feedback:
        final outcome = s.outcomes.last;
        return FeedbackView(
          key: ValueKey('feedback-${s.index}'),
          puzzle: s.puzzle!,
          outcome: outcome,
          answer: null,
          isLast: s.isLast,
          onNext: controller.next,
          hiddenAnswerText:
              'Checked by the server. The right answer stays hidden, because other players can '
              'still play this set.',
        );
      case OnlinePhase.finishing || OnlinePhase.completed:
        return const _Waiting(message: 'Confirming your score…');
    }
  }
}

class _Waiting extends StatelessWidget {
  const _Waiting({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const CircularProgressIndicator(semanticsLabel: 'Loading'),
        const SizedBox(height: Insets.lg),
        Text(message, style: Theme.of(context).textTheme.bodyMedium, textAlign: TextAlign.center),
      ],
    ),
  );
}
