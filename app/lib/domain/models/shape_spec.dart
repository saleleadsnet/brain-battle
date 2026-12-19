/// Vector shape description used by Memory and Odd-One-Out puzzles.
/// Rendering is done in the UI layer with a CustomPainter; this class only
/// describes the shape so it can be validated and compared in pure Dart.
library;

enum ShapeKind {
  circle('circle'),
  square('square'),
  triangle('triangle'),
  diamond('diamond'),
  star('star'),
  hexagon('hexagon'),
  plus('plus'),
  arrow('arrow'),
  heart('heart'),
  moon('moon');

  const ShapeKind(this.id);
  final String id;

  /// Shapes that look different when rotated by 90° steps.
  bool get isRotationSensitive => this == triangle || this == arrow || this == moon;

  static ShapeKind? tryParse(String? id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}

enum ShapeFill {
  solid('solid'),
  outline('outline'),
  striped('striped');

  const ShapeFill(this.id);
  final String id;

  static ShapeFill? tryParse(String? id) {
    for (final f in values) {
      if (f.id == id) return f;
    }
    return null;
  }
}

class ShapeSpec {
  const ShapeSpec({
    required this.kind,
    this.rotation = 0,
    this.fill = ShapeFill.solid,
    this.count = 1,
  });

  final ShapeKind kind;

  /// Clockwise rotation in degrees: 0, 90, 180 or 270.
  final int rotation;
  final ShapeFill fill;

  /// Number of copies drawn in the cell (1–4).
  final int count;

  /// Rotation normalised so that symmetric shapes compare equal.
  int get effectiveRotation => kind.isRotationSensitive ? rotation % 360 : 0;

  /// A value that is equal for shapes a player cannot tell apart.
  String get signature => '${kind.id}|$effectiveRotation|${fill.id}|$count';

  /// Screen-reader description, e.g. "2 striped arrows pointing right".
  String get description {
    final name = count == 1 ? kind.id : '${kind.id}s';
    final fillWord = switch (fill) {
      ShapeFill.solid => 'solid',
      ShapeFill.outline => 'outlined',
      ShapeFill.striped => 'striped',
    };
    final direction = kind.isRotationSensitive ? ' ${_direction()}' : '';
    return '$count $fillWord $name$direction';
  }

  String _direction() {
    // The unrotated arrow, triangle and moon point up.
    return switch (effectiveRotation) {
      90 => 'pointing right',
      180 => 'pointing down',
      270 => 'pointing left',
      _ => 'pointing up',
    };
  }

  static ShapeSpec fromJson(Map<String, Object?> json) {
    final kind = ShapeKind.tryParse(json['shape'] as String?);
    if (kind == null) {
      throw FormatException('Unknown shape', json['shape']);
    }
    final fill = ShapeFill.tryParse((json['fill'] as String?) ?? 'solid');
    if (fill == null) throw FormatException('Unknown fill', json['fill']);
    return ShapeSpec(
      kind: kind,
      rotation: (json['rotation'] as int?) ?? 0,
      fill: fill,
      count: (json['count'] as int?) ?? 1,
    );
  }

  Map<String, Object?> toJson() => {
    'shape': kind.id,
    'rotation': rotation,
    'fill': fill.id,
    'count': count,
  };

  @override
  bool operator ==(Object other) => other is ShapeSpec && other.signature == signature;

  @override
  int get hashCode => signature.hashCode;
}
