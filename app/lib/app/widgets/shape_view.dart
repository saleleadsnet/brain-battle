import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../domain/models/shape_spec.dart';

/// Draws a [ShapeSpec] with vector paths (no image assets, GDD §2).
/// Has a semantic label describing form, fill, count and direction so the
/// shape never relies on colour alone.
class ShapeView extends StatelessWidget {
  const ShapeView({
    super.key,
    required this.spec,
    required this.color,
    this.size = 48,
    this.semanticLabel,
  });

  final ShapeSpec spec;
  final Color color;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: semanticLabel ?? spec.description,
      image: true,
      child: SizedBox.square(
        dimension: size,
        child: CustomPaint(
          painter: ShapePainter(spec: spec, color: color),
        ),
      ),
    );
  }
}

class ShapePainter extends CustomPainter {
  ShapePainter({required this.spec, required this.color});

  final ShapeSpec spec;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final rects = _layout(Offset.zero & size, spec.count);
    for (final r in rects) {
      _paintOne(canvas, r);
    }
  }

  List<Rect> _layout(Rect area, int count) {
    final s = area.shortestSide;
    final center = area.center;
    Rect sq(Offset c, double side) => Rect.fromCenter(center: c, width: side, height: side);
    switch (count) {
      case 1:
        return [sq(center, s * 0.82)];
      case 2:
        final side = s * 0.46;
        return [sq(center.translate(-s * 0.24, 0), side), sq(center.translate(s * 0.24, 0), side)];
      case 3:
        final side = s * 0.42;
        return [
          sq(center.translate(0, -s * 0.22), side),
          sq(center.translate(-s * 0.24, s * 0.22), side),
          sq(center.translate(s * 0.24, s * 0.22), side),
        ];
      default:
        final side = s * 0.4;
        return [
          for (final dx in [-0.23, 0.23])
            for (final dy in [-0.23, 0.23]) sq(center.translate(s * dx, s * dy), side),
        ];
    }
  }

  void _paintOne(Canvas canvas, Rect rect) {
    final path = shapePath(spec.kind, rect.deflate(rect.width * 0.06));
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(spec.effectiveRotation * math.pi / 180);
    canvas.translate(-rect.center.dx, -rect.center.dy);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2, rect.width * 0.07)
      ..strokeJoin = StrokeJoin.round;
    switch (spec.fill) {
      case ShapeFill.solid:
        canvas.drawPath(path, Paint()..color = color);
      case ShapeFill.outline:
        canvas.drawPath(path, stroke);
      case ShapeFill.striped:
        canvas.save();
        canvas.clipPath(path);
        final stripe = Paint()
          ..color = color
          ..strokeWidth = math.max(1.5, rect.width * 0.06);
        final step = rect.width / 6;
        for (var x = rect.left - rect.height; x < rect.right; x += step) {
          canvas.drawLine(Offset(x, rect.bottom), Offset(x + rect.height, rect.top), stripe);
        }
        canvas.restore();
        canvas.drawPath(path, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(ShapePainter old) =>
      old.spec.signature != spec.signature || old.color != color;
}

/// Path for [kind] fitted in [r]. Unrotated arrow, triangle and moon point up.
Path shapePath(ShapeKind kind, Rect r) {
  final w = r.width, h = r.height, l = r.left, t = r.top;
  Offset p(double x, double y) => Offset(l + x * w, t + y * h);
  switch (kind) {
    case ShapeKind.circle:
      return Path()..addOval(r.deflate(w * 0.04));
    case ShapeKind.square:
      return Path()..addRect(r.deflate(w * 0.1));
    case ShapeKind.triangle:
      return Path()
        ..moveTo(p(0.5, 0.06).dx, p(0.5, 0.06).dy)
        ..lineTo(p(0.96, 0.9).dx, p(0.96, 0.9).dy)
        ..lineTo(p(0.04, 0.9).dx, p(0.04, 0.9).dy)
        ..close();
    case ShapeKind.diamond:
      return Path()..addPolygon([p(0.5, 0.02), p(0.92, 0.5), p(0.5, 0.98), p(0.08, 0.5)], true);
    case ShapeKind.star:
      final pts = <Offset>[];
      for (var i = 0; i < 10; i++) {
        final radius = i.isEven ? 0.5 : 0.21;
        final a = -math.pi / 2 + i * math.pi / 5;
        pts.add(p(0.5 + radius * math.cos(a), 0.53 + radius * math.sin(a)));
      }
      return Path()..addPolygon(pts, true);
    case ShapeKind.hexagon:
      return Path()..addPolygon([
        for (var i = 0; i < 6; i++)
          p(0.5 + 0.48 * math.cos(i * math.pi / 3), 0.5 + 0.48 * math.sin(i * math.pi / 3)),
      ], true);
    case ShapeKind.plus:
      return Path()..addPolygon([
        p(0.36, 0.04),
        p(0.64, 0.04),
        p(0.64, 0.36),
        p(0.96, 0.36),
        p(0.96, 0.64),
        p(0.64, 0.64),
        p(0.64, 0.96),
        p(0.36, 0.96),
        p(0.36, 0.64),
        p(0.04, 0.64),
        p(0.04, 0.36),
        p(0.36, 0.36),
      ], true);
    case ShapeKind.arrow:
      return Path()..addPolygon([
        p(0.5, 0.02),
        p(0.94, 0.48),
        p(0.66, 0.48),
        p(0.66, 0.98),
        p(0.34, 0.98),
        p(0.34, 0.48),
        p(0.06, 0.48),
      ], true);
    case ShapeKind.heart:
      return Path()
        ..moveTo(p(0.5, 0.92).dx, p(0.5, 0.92).dy)
        ..cubicTo(
          p(0.1, 0.62).dx,
          p(0.1, 0.62).dy,
          p(-0.05, 0.3).dx,
          p(-0.05, 0.3).dy,
          p(0.25, 0.12).dx,
          p(0.25, 0.12).dy,
        )
        ..cubicTo(
          p(0.4, 0.04).dx,
          p(0.4, 0.04).dy,
          p(0.5, 0.18).dx,
          p(0.5, 0.18).dy,
          p(0.5, 0.26).dx,
          p(0.5, 0.26).dy,
        )
        ..cubicTo(
          p(0.5, 0.18).dx,
          p(0.5, 0.18).dy,
          p(0.6, 0.04).dx,
          p(0.6, 0.04).dy,
          p(0.75, 0.12).dx,
          p(0.75, 0.12).dy,
        )
        ..cubicTo(
          p(1.05, 0.3).dx,
          p(1.05, 0.3).dy,
          p(0.9, 0.62).dx,
          p(0.9, 0.62).dy,
          p(0.5, 0.92).dx,
          p(0.5, 0.92).dy,
        )
        ..close();
    case ShapeKind.moon:
      // Crescent with its horns pointing up.
      final outer = Path()..addOval(r.deflate(w * 0.06));
      final inner = Path()
        ..addOval(Rect.fromCenter(center: p(0.5, 0.3), width: w * 0.8, height: h * 0.72));
      return Path.combine(PathOperation.difference, outer, inner);
  }
}
