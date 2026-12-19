/// The five puzzle categories (GDD §2). [id] is the value used in the bank.
enum PuzzleCategory {
  memory('memory', 'Memory'),
  numberLogic('number_logic', 'Number Logic'),
  oddOneOut('odd_one_out', 'Odd One Out'),
  logic('logic', 'Logical Reasoning'),
  reaction('reaction', 'Reaction');

  const PuzzleCategory(this.id, this.label);

  final String id;
  final String label;

  static PuzzleCategory? tryParse(String? id) {
    for (final c in values) {
      if (c.id == id) return c;
    }
    return null;
  }
}

/// How a puzzle is answered.
enum AnswerFormat {
  mcq('mcq'),
  multiSelect('multi_select'),
  singleTap('single_tap'),
  reaction('reaction');

  const AnswerFormat(this.id);
  final String id;

  static AnswerFormat? tryParse(String? id) {
    for (final f in values) {
      if (f.id == id) return f;
    }
    return null;
  }
}

/// Which bundled pool a puzzle belongs to (GDD §2 "Bank size targets").
enum PuzzlePool {
  daily('daily'),
  practice('practice');

  const PuzzlePool(this.id);
  final String id;

  static PuzzlePool? tryParse(String? id) {
    for (final p in values) {
      if (p.id == id) return p;
    }
    return null;
  }
}

/// Content review status. Only [approved] puzzles are playable.
enum PuzzleStatus {
  draft('draft'),
  approved('approved'),
  retired('retired');

  const PuzzleStatus(this.id);
  final String id;

  static PuzzleStatus? tryParse(String? id) {
    for (final s in values) {
      if (s.id == id) return s;
    }
    return null;
  }
}
