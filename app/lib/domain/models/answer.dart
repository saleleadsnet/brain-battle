/// A player's answer to one puzzle. Serialisable so it can be stored with
/// the result (offline history) and, in Phase 3, sent to the server for
/// re-scoring.
sealed class PlayerAnswer {
  const PlayerAnswer();

  Map<String, Object?> toJson();

  static PlayerAnswer fromJson(Map<String, Object?> json) {
    return switch (json['kind']) {
      'choice' => ChoiceAnswer(json['option'] as String),
      'multi' => MultiSelectAnswer(Set<int>.from(json['cells'] as List)),
      'tap' => TapAnswer(json['cell'] as int),
      'reaction' => ReactionAnswer([for (final t in json['trialsMs'] as List) t as int?]),
      _ => throw FormatException('Unknown answer kind', json['kind']),
    };
  }
}

/// Picked one option of a multiple-choice question.
class ChoiceAnswer extends PlayerAnswer {
  const ChoiceAnswer(this.option);
  final String option;

  @override
  Map<String, Object?> toJson() => {'kind': 'choice', 'option': option};
}

/// Selected a set of grid cells (Memory grid).
class MultiSelectAnswer extends PlayerAnswer {
  const MultiSelectAnswer(this.cells);
  final Set<int> cells;

  @override
  Map<String, Object?> toJson() => {'kind': 'multi', 'cells': (cells.toList()..sort())};
}

/// Tapped one grid cell (Odd One Out).
class TapAnswer extends PlayerAnswer {
  const TapAnswer(this.cell);
  final int cell;

  @override
  Map<String, Object?> toJson() => {'kind': 'tap', 'cell': cell};
}

/// Reaction times per trial in ms; null marks a false start or a miss.
class ReactionAnswer extends PlayerAnswer {
  const ReactionAnswer(this.trialsMs);
  final List<int?> trialsMs;

  @override
  Map<String, Object?> toJson() => {'kind': 'reaction', 'trialsMs': trialsMs};
}
