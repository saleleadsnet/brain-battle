import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/shape_view.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import '../../domain/models/shape_spec.dart';
import 'mcq_puzzle_view.dart';

/// Shared display-phase logic: shows content for a fixed time (not scored),
/// then hides it and starts the timed answer phase. Pausing during display
/// restarts the display; pausing during answering never re-shows content.
mixin _DisplayPhase<T extends StatefulWidget> on State<T> {
  Timer? _displayTimer;
  late bool showing;

  int get displayMs;
  bool get paused;
  bool get answerPhaseAlreadyStarted;
  VoidCallback get onAnswerPhase;

  /// Called every [tickMs] while showing (sequence step).
  void onDisplayTick(int elapsedMs) {}
  int get tickMs => displayMs;

  int _shownMs = 0;

  void initDisplay() {
    showing = !answerPhaseAlreadyStarted;
    if (showing && !paused) _runDisplay();
  }

  void _runDisplay() {
    _displayTimer?.cancel();
    _shownMs = 0;
    onDisplayTick(0);
    _displayTimer = Timer.periodic(Duration(milliseconds: tickMs), (t) {
      _shownMs += tickMs;
      if (_shownMs >= displayMs) {
        t.cancel();
        if (!mounted) return;
        setState(() => showing = false);
        onAnswerPhase();
      } else {
        setState(() => onDisplayTick(_shownMs));
      }
    });
  }

  void didUpdatePaused(bool wasPaused) {
    if (!showing) return;
    if (paused && !wasPaused) {
      _displayTimer?.cancel();
    } else if (!paused && wasPaused) {
      setState(_runDisplay);
    }
  }

  void disposeDisplay() => _displayTimer?.cancel();
}

/// Memory grid: "Tap the tiles that held stars".
class MemoryGridView extends StatefulWidget {
  const MemoryGridView({
    super.key,
    required this.puzzle,
    required this.content,
    required this.paused,
    required this.answerPhaseStarted,
    required this.onAnswerPhase,
    required this.onSubmit,
    this.hintCell,
  });

  final Puzzle puzzle;
  final MemoryGridContent content;
  final bool paused;
  final bool answerPhaseStarted;
  final VoidCallback onAnswerPhase;
  final ValueChanged<PlayerAnswer> onSubmit;

  /// A star tile selected by a Practice hint; it cannot be unselected.
  final int? hintCell;

  @override
  State<MemoryGridView> createState() => _MemoryGridViewState();
}

class _MemoryGridViewState extends State<MemoryGridView> with _DisplayPhase {
  // A resumed puzzle can start with its hint already taken.
  late final _selected = <int>{?widget.hintCell};

  @override
  int get displayMs => widget.content.displayMs;
  @override
  int get tickMs => 100;
  @override
  bool get paused => widget.paused;
  @override
  bool get answerPhaseAlreadyStarted => widget.answerPhaseStarted;
  @override
  VoidCallback get onAnswerPhase => widget.onAnswerPhase;

  int _remainingMs = 0;

  @override
  void onDisplayTick(int elapsedMs) => _remainingMs = displayMs - elapsedMs;

  @override
  void initState() {
    super.initState();
    initDisplay();
  }

  @override
  void didUpdateWidget(MemoryGridView old) {
    super.didUpdateWidget(old);
    didUpdatePaused(old.paused);
    final hint = widget.hintCell;
    if (hint != null && !_selected.contains(hint)) {
      // Make room if the player already picked as many tiles as there are stars.
      if (_selected.length >= widget.content.targets.length) _selected.remove(_selected.last);
      _selected.add(hint);
    }
  }

  @override
  void dispose() {
    disposeDisplay();
    super.dispose();
  }

  void _toggle(int i) {
    if (i == widget.hintCell) return;
    setState(() {
      if (!_selected.remove(i) && _selected.length < widget.content.targets.length) {
        _selected.add(i);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final need = widget.content.targets.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            // Scrolls only when large text leaves too little room for the grid.
            builder: (context, box) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: Insets.lg),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      showing
                          ? 'Memorize the stars… ${(_remainingMs / 1000).ceil()}s'
                          : 'Tap the $need tiles that held stars (${_selected.length}/$need)',
                      style: text.headlineSmall,
                    ),
                  ),
                  const SizedBox(height: Insets.lg),
                  Center(
                    child: MemoryGrid(
                      content: widget.content,
                      showTargets: showing,
                      selected: _selected,
                      onTap: showing ? null : _toggle,
                      maxSize: gridSizeFor(box.maxHeight),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: Insets.sm),
        PrimaryButton(
          key: const ValueKey('submit'),
          label: 'Submit',
          onPressed: showing || _selected.isEmpty
              ? null
              : () => widget.onSubmit(MultiSelectAnswer({..._selected})),
        ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}

/// Grid side for the space a puzzle body has: as large as fits next to the
/// heading, never under 240 dp (the body scrolls instead).
double gridSizeFor(double availableHeight) => (availableHeight - 140).clamp(240.0, 420.0);

/// Grid used during play and in feedback ([review] mode marks hits/misses).
class MemoryGrid extends StatelessWidget {
  const MemoryGrid({
    super.key,
    required this.content,
    required this.showTargets,
    this.selected = const {},
    this.onTap,
    this.review = false,
    this.maxSize = 420,
  });

  final MemoryGridContent content;
  final bool showTargets;
  final Set<int> selected;
  final ValueChanged<int>? onTap;
  final bool review;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final targets = content.targets.toSet();
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = [constraints.maxWidth, maxSize].reduce((a, b) => a < b ? a : b);
        final gap = Insets.sm;
        final cell = (width - gap * (content.cols - 1)) / content.cols;
        final height = cell * content.rows + gap * (content.rows - 1);
        final scale = height > constraints.maxHeight ? constraints.maxHeight / height : 1.0;
        final size = cell * scale;
        // Explicit rows instead of Wrap: rounding can make Wrap push the last
        // cell of a row onto a new line.
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < content.rows; r++) ...[
              if (r > 0) SizedBox(height: gap),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < content.cols; col++) ...[
                    if (col > 0) SizedBox(width: gap),
                    _cell(context, c, r * content.cols + col, size, targets),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  Widget _cell(BuildContext context, BrainColors c, int i, double size, Set<int> targets) {
    final isTarget = targets.contains(i);
    final isSelected = selected.contains(i);
    final showStar = isTarget && (showTargets || review);
    String label = 'Tile ${i + 1}';
    IconData? mark;
    Color border = c.surfaceHigh;
    if (review) {
      if (isTarget && isSelected) {
        label += ', star, you found it';
        mark = Icons.check_circle_rounded;
        border = c.success;
      } else if (isTarget) {
        label += ', star, missed';
        border = c.success;
      } else if (isSelected) {
        label += ', empty, wrong tap';
        mark = Icons.cancel_rounded;
        border = c.error;
      }
    } else {
      if (showStar) label += ', star';
      if (isSelected) {
        label += ', selected';
        border = c.primary;
      }
    }
    return Semantics(
      key: ValueKey('cell-$i'),
      button: onTap != null,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: isSelected && !review ? c.surfaceHigh : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.chip),
          side: BorderSide(color: border, width: border == c.surfaceHigh ? 1.5 : 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap == null ? null : () => onTap!(i),
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (showStar)
                  ShapeView(
                    spec: ShapeSpec(kind: content.symbol),
                    color: c.accent,
                    size: size * 0.6,
                  )
                else if (isSelected && !review)
                  Icon(Icons.touch_app_rounded, color: c.primary, size: size * 0.4),
                if (mark != null)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Icon(
                      mark,
                      size: 18,
                      color: mark == Icons.cancel_rounded ? c.error : c.success,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Memory sequence: symbols one at a time, then "Which one was N-th?".
class MemorySequenceView extends StatefulWidget {
  const MemorySequenceView({
    super.key,
    required this.puzzle,
    required this.content,
    required this.paused,
    required this.answerPhaseStarted,
    required this.onAnswerPhase,
    required this.onSubmit,
    this.ruledOut,
  });

  final Puzzle puzzle;
  final MemorySequenceContent content;
  final bool paused;
  final bool answerPhaseStarted;
  final VoidCallback onAnswerPhase;
  final ValueChanged<PlayerAnswer> onSubmit;

  /// Option removed by a Practice hint.
  final String? ruledOut;

  @override
  State<MemorySequenceView> createState() => _MemorySequenceViewState();
}

class _MemorySequenceViewState extends State<MemorySequenceView> with _DisplayPhase {
  int _step = 0;

  @override
  int get displayMs => widget.content.displayMs;
  @override
  int get tickMs => widget.content.itemMs;
  @override
  bool get paused => widget.paused;
  @override
  bool get answerPhaseAlreadyStarted => widget.answerPhaseStarted;
  @override
  VoidCallback get onAnswerPhase => widget.onAnswerPhase;

  @override
  void onDisplayTick(int elapsedMs) => _step = elapsedMs ~/ widget.content.itemMs;

  @override
  void initState() {
    super.initState();
    initDisplay();
  }

  @override
  void didUpdateWidget(MemorySequenceView old) {
    super.didUpdateWidget(old);
    didUpdatePaused(old.paused);
  }

  @override
  void dispose() {
    disposeDisplay();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final color = c.category(PuzzleCategory.memory);
    if (!showing) {
      return McqPuzzleView(
        puzzle: widget.puzzle,
        onSubmit: widget.onSubmit,
        prompt: widget.puzzle.prompt.replaceFirst('Watch the symbols. ', ''),
        ruledOut: widget.ruledOut,
        optionLeading: (o) => ShapeView(
          spec: ShapeSpec(kind: ShapeKind.tryParse(o)!),
          color: color,
          size: 32,
          semanticLabel: o,
        ),
      );
    }
    final kind = widget.content.items[_step.clamp(0, widget.content.items.length - 1)];
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: Insets.lg),
        Text('Watch the order…', style: text.headlineSmall),
        const SizedBox(height: Insets.sm),
        Text('Symbol ${_step + 1} of ${widget.content.items.length}', style: text.bodyMedium),
        Expanded(
          child: Center(
            child: Semantics(
              liveRegion: true,
              label: 'Symbol ${_step + 1}: ${kind.id}',
              excludeSemantics: true,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: ShapeView(
                  key: ValueKey(_step),
                  spec: ShapeSpec(kind: kind),
                  color: color,
                  size: 160,
                ),
              ),
            ),
          ),
        ),
        const PrimaryButton(label: 'Submit', onPressed: null),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}
