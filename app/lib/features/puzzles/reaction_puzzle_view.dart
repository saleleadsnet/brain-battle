import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/shape_view.dart';
import '../../domain/grading.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import '../../domain/models/shape_spec.dart';

enum _TrialPhase { waiting, target, result }

/// Five reaction trials. Tap anywhere in the arena when the target shows.
/// Early taps are false starts; no tap within 1 s is a miss. Pausing cancels
/// the current trial, which restarts on resume (completed trials are kept).
class ReactionPuzzleView extends ConsumerStatefulWidget {
  const ReactionPuzzleView({
    super.key,
    required this.puzzle,
    required this.content,
    required this.paused,
    required this.onSubmit,
  });

  final Puzzle puzzle;
  final ReactionContent content;
  final bool paused;
  final ValueChanged<PlayerAnswer> onSubmit;

  @override
  ConsumerState<ReactionPuzzleView> createState() => _ReactionPuzzleViewState();
}

class _ReactionPuzzleViewState extends ConsumerState<ReactionPuzzleView> {
  static const _resultMs = 700;

  final _results = <int?>[];
  _TrialPhase _phase = _TrialPhase.waiting;
  Timer? _timer;
  Stopwatch? _stopwatch;
  String _message = '';

  @override
  void initState() {
    super.initState();
    if (!widget.paused) _startTrial();
  }

  @override
  void didUpdateWidget(ReactionPuzzleView old) {
    super.didUpdateWidget(old);
    if (widget.paused && !old.paused) {
      _timer?.cancel();
      _stopwatch?.stop();
    } else if (!widget.paused && old.paused) {
      _startTrial();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTrial() {
    _timer?.cancel();
    // Paused while showing the last trial's result: submit on resume
    // instead of waiting forever.
    if (_results.length >= widget.content.trials) {
      widget.onSubmit(ReactionAnswer(List.of(_results)));
      return;
    }
    setState(() {
      _phase = _TrialPhase.waiting;
      _message = 'Wait for the ${widget.content.target.id}…';
    });
    _timer = Timer(Duration(milliseconds: widget.content.delaysMs[_results.length]), _showTarget);
  }

  void _showTarget() {
    if (!mounted) return;
    setState(() {
      _phase = _TrialPhase.target;
      _message = 'Tap now!';
    });
    _stopwatch = clock.stopwatch()..start();
    unawaited(ref.read(feedbackServiceProvider).cue());
    _timer = Timer(
      const Duration(milliseconds: reactionMaxValidMs + 1),
      () => _record(null, 'Too slow'),
    );
  }

  void _onTap() {
    if (widget.paused) return;
    switch (_phase) {
      case _TrialPhase.waiting:
        _record(null, 'Too early!');
      case _TrialPhase.target:
        final ms = _stopwatch!.elapsedMilliseconds;
        _record(ms, ms < reactionMinValidMs ? 'Too early!' : '$ms ms');
      case _TrialPhase.result:
        break;
    }
  }

  void _record(int? ms, String message) {
    _timer?.cancel();
    _stopwatch?.stop();
    setState(() {
      _results.add(ms);
      _phase = _TrialPhase.result;
      _message = message;
    });
    _timer = Timer(const Duration(milliseconds: _resultMs), () {
      if (!mounted) return;
      if (_results.length >= widget.content.trials) {
        widget.onSubmit(ReactionAnswer(List.of(_results)));
      } else {
        _startTrial();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    final color = c.category(PuzzleCategory.reaction);
    final showTarget = _phase == _TrialPhase.target;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.lg),
        Text(
          'Trial ${(_results.length + (_phase == _TrialPhase.result ? 0 : 1)).clamp(1, widget.content.trials)} of ${widget.content.trials}',
          style: text.headlineSmall,
        ),
        const SizedBox(height: Insets.md),
        Expanded(
          child: Semantics(
            button: true,
            label: 'Reaction area. $_message',
            liveRegion: true,
            excludeSemantics: true,
            child: GestureDetector(
              key: const ValueKey('reaction-arena'),
              behavior: HitTestBehavior.opaque,
              onTapDown: (_) => _onTap(),
              child: Container(
                decoration: BoxDecoration(
                  color: showTarget ? color.withValues(alpha: 0.16) : c.surface,
                  borderRadius: BorderRadius.circular(Radii.card),
                  border: Border.all(color: showTarget ? color : c.surfaceHigh, width: 3),
                ),
                child: LayoutBuilder(
                  builder: (context, box) {
                    final shape = (box.maxHeight * 0.4).clamp(48.0, 140.0);
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(
                          height: shape,
                          child: showTarget
                              ? ShapeView(
                                  spec: ShapeSpec(kind: widget.content.target),
                                  color: color,
                                  size: shape,
                                )
                              : null,
                        ),
                        const SizedBox(height: Insets.md),
                        Flexible(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: Insets.md),
                            child: Text(
                              _message,
                              style: text.headlineSmall,
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: Insets.md),
        _TrialRow(results: _results, total: widget.content.trials),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}

class _TrialRow extends StatelessWidget {
  const _TrialRow({required this.results, required this.total});

  final List<int?> results;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final text = Theme.of(context).textTheme;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: Insets.xs,
      runSpacing: Insets.xs,
      children: [
        for (var i = 0; i < total; i++)
          Semantics(
            label: i < results.length
                ? 'Trial ${i + 1}: ${validReactionTimes([results[i]]).isEmpty ? 'not counted' : '${results[i]} milliseconds'}'
                : 'Trial ${i + 1}: not played yet',
            excludeSemantics: true,
            child: Chip(
              label: Text(
                i < results.length
                    ? (validReactionTimes([results[i]]).isEmpty ? '✕' : '${results[i]}')
                    : '–',
                style: text.labelLarge,
              ),
              backgroundColor: c.surface,
              side: BorderSide(color: c.surfaceHigh),
              visualDensity: VisualDensity.compact,
            ),
          ),
      ],
    );
  }
}
