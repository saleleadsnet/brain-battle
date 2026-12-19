import 'dart:convert';

import 'models/puzzle.dart';
import 'models/puzzle_category.dart';
import 'models/puzzle_content.dart';
import 'models/shape_spec.dart';
import 'scoring.dart';

/// Text length limits for readability on 360 dp screens at 1.0–2.0 scale.
const int maxPromptLength = 120;
const int maxLogicPromptLength = 300;
const int maxOptionLength = 40;
const int maxExplanationLength = 220;

/// One problem found in the bank.
class ValidationIssue {
  const ValidationIssue(this.puzzleId, this.message);

  final String? puzzleId;
  final String message;

  @override
  String toString() => puzzleId == null ? message : '$puzzleId: $message';
}

/// Build-time and load-time bank validator (GDD §3).
///
/// Run by `dart run tool/validate_bank.dart`, by the unit test suite, and by
/// the app when it loads the bank. Any issue fails the build.
class PuzzleValidator {
  const PuzzleValidator();

  /// Validates one bank. [requiredPool] is the pool that must have approved
  /// puzzles in every category (Daily for `bank_v1.json`, Practice for
  /// `practice_v1.json`).
  List<ValidationIssue> validateBank(
    PuzzleBank bank, {
    PuzzlePool requiredPool = PuzzlePool.daily,
  }) {
    final issues = <ValidationIssue>[];
    final seen = <String>{};
    final contentOwner = <String, String>{};
    final tilesOwner = <String, String>{};
    for (final p in bank.puzzles) {
      if (!seen.add(p.id)) {
        issues.add(ValidationIssue(p.id, 'duplicate id'));
      }
      // The same puzzle under two ids (in any pool) is a duplicate: it
      // would repeat in the Daily 5, or leak Daily puzzles into Practice.
      final owner = contentOwner.putIfAbsent(contentKey(p), () => p.id);
      if (owner != p.id) {
        issues.add(ValidationIssue(p.id, 'same content as $owner'));
      }
      issues.addAll(validatePuzzle(p));
      if (p.pool != requiredPool) {
        issues.add(ValidationIssue(p.id, 'pool must be ${requiredPool.id} in this bank'));
      }
      if (p.sinceMajor < 1 || p.sinceMajor > bank.majorVersion) {
        issues.add(ValidationIssue(p.id, 'sinceMajor must be 1–${bank.majorVersion}'));
      }
      // Daily only: the same odd-one-out tiles with the odd tile moved look
      // like a repeat to players. (Practice has known near-repeats among its
      // rotation items; see PHASE2_REPORT.md, so the rule is not applied there.)
      final tiles = requiredPool == PuzzlePool.daily ? oddOneOutTilesKey(p) : null;
      if (tiles != null) {
        final twin = tilesOwner.putIfAbsent(tiles, () => p.id);
        if (twin != p.id) {
          issues.add(ValidationIssue(p.id, 'same tiles as $twin (only the odd tile moved)'));
        }
      }
    }
    for (final category in PuzzleCategory.values) {
      if (bank.playable(category, requiredPool).isEmpty) {
        issues.add(
          ValidationIssue(null, 'no approved ${requiredPool.id} puzzles for ${category.id}'),
        );
      }
    }
    return issues;
  }

  /// The Daily and Practice banks must not share ids or content, so Practice
  /// and friend challenges can never reveal a Daily puzzle (GDD §2, §8.1).
  List<ValidationIssue> validateCrossBank(PuzzleBank daily, PuzzleBank practice) {
    final issues = <ValidationIssue>[];
    final dailyIds = {for (final p in daily.puzzles) p.id};
    final dailyContent = {for (final p in daily.puzzles) contentKey(p): p.id};
    for (final p in practice.puzzles) {
      if (dailyIds.contains(p.id)) {
        issues.add(ValidationIssue(p.id, 'id also used in the daily bank'));
      }
      final twin = dailyContent[contentKey(p)];
      if (twin != null) {
        issues.add(ValidationIssue(p.id, 'same content as daily puzzle $twin'));
      }
    }
    return issues;
  }

  /// For an odd-one-out puzzle: its grid size, the common tile and the odd
  /// tile, ignoring where the odd tile sits. Null for other puzzles or a grid
  /// without exactly one odd tile.
  static String? oddOneOutTilesKey(Puzzle p) {
    final c = p.content;
    if (c is! OddOneOutContent) return null;
    final odd = c.computeOddIndex();
    if (odd == null) return null;
    final common = c.cells[odd == 0 ? 1 : 0];
    return jsonEncode([c.size, common.toJson(), c.cells[odd].toJson()]);
  }

  /// What makes two puzzles "the same" for players: category, prompt,
  /// content and answers (not id, pool, difficulty or wording of the
  /// explanation).
  static String contentKey(Puzzle p) => jsonEncode([
    p.category.id,
    p.prompt.trim().toLowerCase(),
    p.content.toJson(),
    [...p.options]..sort(),
    [...p.accepted]..sort(),
  ]);

  List<ValidationIssue> validatePuzzle(Puzzle p) {
    final issues = <ValidationIssue>[];
    void fail(String message) => issues.add(ValidationIssue(p.id, message));

    if (!RegExp(r'^[a-z]+-\d{6}$').hasMatch(p.id)) {
      fail('id must look like "num-000123"');
    }
    if (p.difficulty < 1 || p.difficulty > 3) fail('difficulty must be 1–3');
    if (p.rev < 1) fail('rev must be ≥ 1');
    if (p.prompt.trim().isEmpty) fail('empty prompt');
    final promptLimit = p.category == PuzzleCategory.logic ? maxLogicPromptLength : maxPromptLength;
    if (p.prompt.length > promptLimit) fail('prompt longer than $promptLimit chars');
    if (p.explanation.trim().isEmpty) fail('missing explanation');
    if (p.explanation.length > maxExplanationLength) {
      fail('explanation longer than $maxExplanationLength chars');
    }
    for (final o in p.options) {
      if (o.trim().isEmpty) fail('empty option');
      if (o.length > maxOptionLength) fail('option "$o" longer than $maxOptionLength chars');
    }
    if (p.parMs <= 0) fail('parMs must be > 0');
    if (p.parMs >= p.timeLimitMs) fail('parMs must be < timeLimitMs');

    final expected = _expectedFormat(p.category, p.content);
    if (expected == null) {
      fail('content type "${p.content.type}" not allowed for ${p.category.id}');
    } else if (expected != p.answerFormat) {
      fail('answerFormat must be ${expected.id} for content ${p.content.type}');
    }

    switch (p.answerFormat) {
      case AnswerFormat.mcq:
        _checkMcq(p, fail);
      case AnswerFormat.singleTap:
        _checkOddOneOut(p, fail);
      case AnswerFormat.multiSelect:
        _checkMemoryGrid(p, fail);
      case AnswerFormat.reaction:
        _checkReaction(p, fail);
    }

    final content = p.content;
    if (content is MemorySequenceContent) _checkMemorySequence(p, content, fail);
    return issues;
  }

  AnswerFormat? _expectedFormat(PuzzleCategory category, PuzzleContent content) {
    return switch ((category, content)) {
      (PuzzleCategory.memory, MemoryGridContent()) => AnswerFormat.multiSelect,
      (PuzzleCategory.memory, MemorySequenceContent()) => AnswerFormat.mcq,
      (PuzzleCategory.numberLogic, TextContent(type: 'sequence' || 'operator' || 'chain')) =>
        AnswerFormat.mcq,
      (PuzzleCategory.oddOneOut, OddOneOutContent()) => AnswerFormat.singleTap,
      (PuzzleCategory.logic, TextContent(type: 'text')) => AnswerFormat.mcq,
      (PuzzleCategory.reaction, ReactionContent()) => AnswerFormat.reaction,
      _ => null,
    };
  }

  void _checkMcq(Puzzle p, void Function(String) fail) {
    if (p.options.length < 3 || p.options.length > 4) fail('MCQ needs 3–4 options');
    if (p.options.toSet().length != p.options.length) fail('duplicate options');
    if (p.accepted.isEmpty) {
      fail('missing accepted answer');
    } else if (p.accepted.length > 1) {
      fail('more than one correct option');
    } else if (!p.options.contains(p.accepted.single)) {
      fail('accepted answer not in options');
    }
  }

  void _checkOddOneOut(Puzzle p, void Function(String) fail) {
    final c = p.content;
    if (c is! OddOneOutContent) return;
    if (c.size < 3 || c.size > 4) fail('odd-one-out grid must be 3×3 or 4×4');
    if (c.cells.length != c.size * c.size) fail('cell count must be size²');
    for (final cell in c.cells) {
      if (cell.rotation % 90 != 0 || cell.rotation < 0 || cell.rotation >= 360) {
        fail('rotation must be 0, 90, 180 or 270');
      }
      if (cell.count < 1 || cell.count > 4) fail('shape count must be 1–4');
    }
    final odd = c.computeOddIndex();
    if (odd == null) {
      fail('grid must have exactly one odd item');
    }
    if (p.accepted.length != 1) {
      fail('accepted must hold the odd cell index');
    } else if (odd != null && p.accepted.single != '$odd') {
      fail('accepted ${p.accepted.single} is not the odd cell ($odd)');
    }
  }

  void _checkMemoryGrid(Puzzle p, void Function(String) fail) {
    final c = p.content;
    if (c is! MemoryGridContent) return;
    if (c.rows < 2 || c.rows > 5 || c.cols < 2 || c.cols > 5) {
      fail('memory grid must be 2–5 × 2–5');
    }
    if (c.targets.isEmpty) fail('memory grid needs targets');
    if (c.targets.length > c.cellCount) fail('more targets than cells');
    if (c.targets.length >= c.cellCount) fail('targets must leave empty cells');
    if (c.targets.toSet().length != c.targets.length) fail('duplicate targets');
    if (c.targets.any((t) => t < 0 || t >= c.cellCount)) fail('target out of range');
    if (c.displayMs < 1000 || c.displayMs > 10000) fail('displayMs must be 1000–10000');
    final accepted = p.accepted.map(int.tryParse).toSet();
    if (p.accepted.isEmpty) {
      fail('missing accepted answer');
    } else if (accepted.length != c.targets.length || !accepted.containsAll(c.targets)) {
      fail('accepted must equal targets');
    }
  }

  void _checkMemorySequence(Puzzle p, MemorySequenceContent c, void Function(String) fail) {
    if (c.items.length < 3 || c.items.length > 8) fail('sequence length must be 3–8');
    if (c.askPosition < 1 || c.askPosition > c.items.length) {
      fail('askPosition out of range');
      return;
    }
    if (c.itemMs < 400 || c.itemMs > 3000) fail('itemMs must be 400–3000');
    final answer = c.items[c.askPosition - 1].id;
    if (p.accepted.length == 1 && p.accepted.single != answer) {
      fail('accepted must be the symbol at askPosition ($answer)');
    }
    for (final o in p.options) {
      if (ShapeKind.tryParse(o) == null) fail('option "$o" is not a known symbol');
    }
  }

  void _checkReaction(Puzzle p, void Function(String) fail) {
    final c = p.content;
    if (c is! ReactionContent) return;
    if (c.trials != 5) fail('reaction needs exactly 5 trials');
    if (c.delaysMs.any((d) => d < 1000 || d > 3000)) {
      fail('reaction delays must be 1000–3000 ms');
    }
    if (p.timeLimitMs != reactionLimitMs || p.parMs != reactionParMs) {
      fail('reaction must use timeLimitMs $reactionLimitMs and parMs $reactionParMs');
    }
  }
}
