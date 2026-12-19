import 'package:material_ui/material_ui.dart';

import '../../app/theme/app_theme.dart';
import '../../app/theme/brain_colors.dart';
import '../../app/widgets/common.dart';
import '../../app/widgets/shape_view.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import 'memory_puzzle_view.dart' show gridSizeFor;

/// Grid of shapes; tap the different one, then submit.
class OddOneOutView extends StatefulWidget {
  const OddOneOutView({
    super.key,
    required this.puzzle,
    required this.content,
    required this.onSubmit,
  });

  final Puzzle puzzle;
  final OddOneOutContent content;
  final ValueChanged<PlayerAnswer> onSubmit;

  @override
  State<OddOneOutView> createState() => _OddOneOutViewState();
}

class _OddOneOutViewState extends State<OddOneOutView> {
  int? _selected;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: Insets.lg),
                  Text(widget.puzzle.prompt, style: Theme.of(context).textTheme.headlineSmall),
                  const SizedBox(height: Insets.lg),
                  Center(
                    child: ShapeGrid(
                      content: widget.content,
                      selected: _selected,
                      onTap: (i) => setState(() => _selected = i),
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
          onPressed: _selected == null ? null : () => widget.onSubmit(TapAnswer(_selected!)),
        ),
        const SizedBox(height: Insets.lg),
      ],
    );
  }
}

/// Square grid of [ShapeView]s. With [highlight] it marks the odd tile
/// (feedback mode) instead of accepting taps.
class ShapeGrid extends StatelessWidget {
  const ShapeGrid({
    super.key,
    required this.content,
    this.selected,
    this.onTap,
    this.highlight,
    this.maxSize = 420,
  });

  final OddOneOutContent content;
  final int? selected;
  final ValueChanged<int>? onTap;
  final int? highlight;
  final double maxSize;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final shapeColor = c.category(PuzzleCategory.oddOneOut);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = [
          constraints.maxWidth,
          constraints.maxHeight,
          maxSize,
        ].reduce((a, b) => a < b ? a : b);
        final n = content.size;
        final gap = Insets.sm;
        final cell = (side - gap * (n - 1)) / n;
        Widget tile(int i) => _Tile(
          key: ValueKey('tile-$i'),
          size: cell,
          index: i,
          selected: selected == i,
          highlighted: highlight == i,
          onTap: onTap == null ? null : () => onTap!(i),
          child: ShapeView(
            spec: content.cells[i],
            color: shapeColor,
            size: cell * 0.7,
            semanticLabel: 'Tile ${i + 1}: ${content.cells[i].description}',
          ),
        );
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var r = 0; r < n; r++) ...[
              if (r > 0) SizedBox(height: gap),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var col = 0; col < n; col++) ...[
                    if (col > 0) SizedBox(width: gap),
                    tile(r * n + col),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    super.key,
    required this.size,
    required this.index,
    required this.selected,
    required this.highlighted,
    required this.onTap,
    required this.child,
  });

  final double size;
  final int index;
  final bool selected;
  final bool highlighted;
  final VoidCallback? onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final border = highlighted ? c.success : (selected ? c.primary : c.surfaceHigh);
    return Semantics(
      button: onTap != null,
      selected: selected,
      child: Material(
        color: selected ? c.surfaceHigh : c.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.chip),
          side: BorderSide(color: border, width: selected || highlighted ? 3 : 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox.square(
            dimension: size,
            child: Stack(
              alignment: Alignment.center,
              children: [
                child,
                if (highlighted)
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Icon(Icons.check_circle_rounded, color: c.success, size: 18),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
