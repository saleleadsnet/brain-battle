import 'shape_spec.dart';

/// Category-specific puzzle parameters (the `content` object in the bank).
sealed class PuzzleContent {
  const PuzzleContent();

  String get type;

  static PuzzleContent fromJson(Map<String, Object?> json) {
    final type = json['type'];
    return switch (type) {
      'memory_grid' => MemoryGridContent.fromJson(json),
      'memory_sequence' => MemorySequenceContent.fromJson(json),
      'sequence' || 'operator' || 'chain' => TextContent(type as String),
      'text' => const TextContent('text'),
      'odd_one_out' => OddOneOutContent.fromJson(json),
      'reaction' => ReactionContent.fromJson(json),
      _ => throw FormatException('Unknown content type', type),
    };
  }

  Map<String, Object?> toJson();
}

/// Text-only puzzles (Number Logic and Logical Reasoning). The [type] is a
/// sub-kind used for authoring statistics: sequence, operator, chain, text.
class TextContent extends PuzzleContent {
  const TextContent(this.type);

  @override
  final String type;

  @override
  Map<String, Object?> toJson() => {'type': type};
}

/// "Tap the tiles that held stars": [targets] are 0-based cell indices.
class MemoryGridContent extends PuzzleContent {
  const MemoryGridContent({
    required this.rows,
    required this.cols,
    required this.targets,
    required this.symbol,
    required this.displayMs,
  });

  final int rows;
  final int cols;
  final List<int> targets;
  final ShapeKind symbol;
  final int displayMs;

  int get cellCount => rows * cols;

  @override
  String get type => 'memory_grid';

  static MemoryGridContent fromJson(Map<String, Object?> json) {
    final symbol = ShapeKind.tryParse(json['symbol'] as String?);
    if (symbol == null) throw FormatException('Unknown symbol', json['symbol']);
    return MemoryGridContent(
      rows: json['rows'] as int,
      cols: json['cols'] as int,
      targets: List<int>.from(json['targets'] as List),
      symbol: symbol,
      displayMs: json['displayMs'] as int,
    );
  }

  @override
  Map<String, Object?> toJson() => {
    'type': type,
    'rows': rows,
    'cols': cols,
    'targets': targets,
    'symbol': symbol.id,
    'displayMs': displayMs,
  };
}

/// Symbols shown one at a time; then "Which symbol was N-th?".
class MemorySequenceContent extends PuzzleContent {
  const MemorySequenceContent({
    required this.items,
    required this.itemMs,
    required this.askPosition,
  });

  final List<ShapeKind> items;
  final int itemMs;

  /// 1-based position the question asks about.
  final int askPosition;

  int get displayMs => items.length * itemMs;

  @override
  String get type => 'memory_sequence';

  static MemorySequenceContent fromJson(Map<String, Object?> json) {
    final items = [
      for (final id in json['items'] as List)
        ShapeKind.tryParse(id as String) ?? (throw FormatException('Unknown symbol', id)),
    ];
    return MemorySequenceContent(
      items: items,
      itemMs: json['itemMs'] as int,
      askPosition: json['askPosition'] as int,
    );
  }

  @override
  Map<String, Object?> toJson() => {
    'type': type,
    'items': [for (final i in items) i.id],
    'itemMs': itemMs,
    'askPosition': askPosition,
  };
}

/// A square grid of shapes where exactly one differs.
class OddOneOutContent extends PuzzleContent {
  const OddOneOutContent({required this.size, required this.cells});

  /// Grid is [size] × [size].
  final int size;
  final List<ShapeSpec> cells;

  @override
  String get type => 'odd_one_out';

  /// Index of the single cell whose signature appears exactly once while all
  /// other cells share one signature; null if the grid is not a valid
  /// odd-one-out (zero or several odd cells).
  int? computeOddIndex() {
    if (cells.length < 3) return null;
    final counts = <String, int>{};
    for (final c in cells) {
      counts[c.signature] = (counts[c.signature] ?? 0) + 1;
    }
    if (counts.length != 2) return null;
    final odd = counts.entries.where((e) => e.value == 1).toList();
    if (odd.length != 1) return null;
    return cells.indexWhere((c) => c.signature == odd.single.key);
  }

  static OddOneOutContent fromJson(Map<String, Object?> json) {
    return OddOneOutContent(
      size: json['size'] as int,
      cells: [
        for (final c in json['cells'] as List)
          ShapeSpec.fromJson(Map<String, Object?>.from(c as Map)),
      ],
    );
  }

  @override
  Map<String, Object?> toJson() => {
    'type': type,
    'size': size,
    'cells': [for (final c in cells) c.toJson()],
  };
}

/// Reaction trials: after each delay the target appears; tap fast.
class ReactionContent extends PuzzleContent {
  const ReactionContent({required this.delaysMs, required this.target});

  final List<int> delaysMs;
  final ShapeKind target;

  int get trials => delaysMs.length;

  @override
  String get type => 'reaction';

  static ReactionContent fromJson(Map<String, Object?> json) {
    final target = ShapeKind.tryParse(json['target'] as String?);
    if (target == null) throw FormatException('Unknown target', json['target']);
    final delays = List<int>.from(json['delaysMs'] as List);
    final trials = json['trials'] as int?;
    if (trials != null && trials != delays.length) {
      throw const FormatException('trials does not match delaysMs length');
    }
    return ReactionContent(delaysMs: delays, target: target);
  }

  @override
  Map<String, Object?> toJson() => {
    'type': type,
    'trials': trials,
    'delaysMs': delaysMs,
    'target': target.id,
  };
}
