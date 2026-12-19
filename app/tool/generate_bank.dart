// Authoring-time puzzle bank generator (GDD §2 "Content strategy").
//
// Run from app/:  dart run tool/generate_bank.dart
//
// Produces assets/puzzles/bank_v1.json (Daily pool) and
// assets/puzzles/practice_v1.json (Practice pool, Phase 2) from:
//   * ../content/logic_v1.json      hand-written Logical Reasoning items (Daily)
//   * ../content/logic_practice_v1.json  the same for Practice
//   * deterministic template generators below for Number Logic and
//     Odd-One-Out, and parameter sets for Memory and Reaction.
//
// The generator is seeded, so running it again gives byte-identical output.
// It runs only on a developer machine; the app never generates puzzles.
// Every generated item must be human-reviewed before release (TEST_PLAN §8).
import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/core/hashing.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/shape_spec.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';

const bankVersion = '2026.12.0';
const perCategory = 30;

/// Practice bank (Phase 2). The major version goes into offline challenge
/// codes (GDD §8.1): puzzles may be added to a major version only with
/// `sinceMajor` set to a new major, never edited in ways that change answers.
const practiceBankVersion = 'practice-1.0';
const practiceMajorVersion = 1;
const practicePerCategory = 60;

/// Generation settings for one pool.
class _Pool {
  const _Pool({
    required this.pool,
    required this.idPrefix,
    required this.count,
    required this.seedTag,
    required this.version,
    required this.difficulty,
    required this.dedupe,
  });

  final String pool;
  final String idPrefix;
  final int count;
  final String seedTag;
  final String version;
  final int Function(int) difficulty;

  /// Redraw items whose content already exists (Practice only; the Daily
  /// output must stay byte-identical).
  final bool dedupe;

  String id(String category, int i) => '$idPrefix$category-${(i + 1).toString().padLeft(6, '0')}';
  int seed(String category) => fnv1a32('gen$seedTag|$category|$version');
}

const _daily = _Pool(
  pool: 'daily',
  idPrefix: '',
  count: perCategory,
  seedTag: '',
  version: bankVersion,
  difficulty: _difficulty,
  dedupe: false,
);

const _practice = _Pool(
  pool: 'practice',
  idPrefix: 'p',
  count: practicePerCategory,
  seedTag: '|practice',
  version: practiceBankVersion,
  difficulty: _practiceDifficulty,
  dedupe: true,
);

/// Content already used by any generated item (Daily first), so Practice
/// never repeats a Daily puzzle.
final _seenContent = <String>{};
final _seenPrompts = <String>{};
var _redraws = 0;

void main(List<String> args) {
  final daily = <Map<String, Object?>>[
    ..._memory(_daily),
    ..._numberLogic(_daily),
    ..._oddOneOut(_daily),
    ..._logic(_daily, '../content/logic_v1.json'),
    ..._reaction(_daily),
  ];
  for (final p in daily) {
    _seenContent.add(_key(p));
  }
  final practice = <Map<String, Object?>>[
    ..._memory(_practice),
    ..._numberLogic(_practice),
    ..._oddOneOut(_practice),
    ..._logic(_practice, '../content/logic_practice_v1.json'),
    ..._reaction(_practice),
  ];
  final dailyJson = {'schemaVersion': 1, 'bankVersion': bankVersion, 'puzzles': daily};
  final practiceJson = {
    'schemaVersion': 1,
    'bankVersion': practiceBankVersion,
    'majorVersion': practiceMajorVersion,
    'puzzles': practice,
  };

  const validator = PuzzleValidator();
  final dailyBank = PuzzleBank.fromJson(dailyJson);
  final practiceBank = PuzzleBank.fromJson(practiceJson);
  final issues = [
    ...validator.validateBank(dailyBank),
    ...validator.validateBank(practiceBank, requiredPool: PuzzlePool.practice),
    ...validator.validateCrossBank(dailyBank, practiceBank),
  ];
  if (issues.isNotEmpty) {
    stderr.writeln('Generated bank is invalid:');
    for (final i in issues) {
      stderr.writeln('  $i');
    }
    exitCode = 1;
    return;
  }
  const encoder = JsonEncoder.withIndent('  ');
  for (final (path, json, count, version) in [
    ('assets/puzzles/bank_v1.json', dailyJson, daily.length, bankVersion),
    ('assets/puzzles/practice_v1.json', practiceJson, practice.length, practiceBankVersion),
  ]) {
    File(path).writeAsStringSync('${encoder.convert(json)}\n');
    stdout.writeln('Wrote $count puzzles to $path (bank $version)');
  }
}

/// Same notion of "same puzzle" as the validator, on the raw record.
String _key(Map<String, Object?> p) => PuzzleValidator.contentKey(Puzzle.fromJson(p));

/// Practice difficulty spread for 40 items: 13 easy, 14 medium, 13 hard.
int _practiceDifficulty(int i) => i < 20 ? 1 : (i < 40 ? 2 : 3);

Map<String, Object?> _record({
  required String id,
  String pool = 'daily',
  required String category,
  required int difficulty,
  required String prompt,
  required Map<String, Object?> content,
  required String answerFormat,
  List<String> options = const [],
  required List<String> accepted,
  required String explanation,
  required int timeLimitMs,
  required int parMs,
  int rev = 1,
}) => {
  'id': id,
  'category': category,
  'pool': pool,
  'difficulty': difficulty,
  'locale': 'en',
  'status': 'approved',
  'prompt': prompt,
  'content': content,
  'answerFormat': answerFormat,
  'options': options,
  'accepted': accepted,
  'explanation': explanation,
  'timeLimitMs': timeLimitMs,
  'parMs': parMs,
  'rev': rev,
};

/// Difficulty for the i-th item: 10 easy, 12 medium, 8 hard.
int _difficulty(int i) => i < 10 ? 1 : (i < 22 ? 2 : 3);

String _ordinal(int n) => switch (n) {
  1 => '1st',
  2 => '2nd',
  3 => '3rd',
  _ => '${n}th',
};

// ---------------------------------------------------------------- Memory --

const _memorySymbols = [
  ShapeKind.star,
  ShapeKind.circle,
  ShapeKind.triangle,
  ShapeKind.square,
  ShapeKind.diamond,
  ShapeKind.heart,
  ShapeKind.moon,
  ShapeKind.hexagon,
  ShapeKind.plus,
];

/// Reviewed corrections to generated Memory grids (Phase 1 final review,
/// docs/PHASE1_FINAL_REVIEW.md). Applied after the random draw so the
/// generator's sequence, and every other item, stays unchanged; each one
/// bumps `rev`.
const _memoryGridOverrides = <String, List<int>>{
  // Was identical to mem-000003 (targets 1, 6, 7).
  'mem-000008': [0, 5, 7],
};

/// Faiz's puzzle decisions (Phase 2 final review): these sequences asked for
/// the 1st symbol, which is easier than their label. They now ask a middle
/// position. The draw is unchanged, so no other item moves; each bumps `rev`.
const _memoryAskOverrides = <String, int>{
  'mem-000014': 3,
  'mem-000017': 4,
  'mem-000022': 3,
  'mem-000029': 4,
};

List<Map<String, Object?>> _memory(_Pool g) {
  final rng = Mulberry32(g.seed('memory'));
  final result = <Map<String, Object?>>[];
  for (var i = 0; i < g.count; i++) {
    final d = g.difficulty(i);
    final id = g.id('mem', i);
    // Two of every five items are sequences, the rest grids.
    if (i % 5 == 1 || i % 5 == 3) {
      final length = 3 + d; // 4, 5, 6
      final pool = deterministicShuffle(_memorySymbols, rng.nextUint32());
      final items = pool.take(length).toList();
      final drawnAsk = 1 + rng.nextInt(length);
      final askOverride = g.pool == 'daily' ? _memoryAskOverrides[id] : null;
      final ask = askOverride ?? drawnAsk;
      final answer = items[ask - 1];
      final distractors = [
        ...items.where((s) => s != answer),
        ...pool.skip(length),
      ].take(3).toList();
      final options = deterministicShuffle(
        [answer, ...distractors].map((s) => s.id).toList(),
        rng.nextUint32(),
      );
      result.add(
        _record(
          id: id,
          pool: g.pool,
          category: 'memory',
          difficulty: d,
          prompt: 'Watch the symbols. Which one was ${_ordinal(ask)}?',
          content: {
            'type': 'memory_sequence',
            'items': items.map((s) => s.id).toList(),
            'itemMs': const [900, 800, 700][d - 1],
            'askPosition': ask,
          },
          answerFormat: 'mcq',
          options: options,
          accepted: [answer.id],
          explanation: 'The order was: ${items.map((s) => s.id).join(', ')}.',
          timeLimitMs: 30000,
          parMs: 8000,
          rev: askOverride == null ? 1 : 2,
        ),
      );
      if (g.dedupe && !_seenContent.add(_key(result.last))) {
        result.removeLast();
        if (++_redraws > 10000) throw StateError('Generator cannot find new content');
        i--; // Same content as an earlier item: draw again.
        continue;
      }
    } else {
      final (rows, cols, count, displayMs) = switch (d) {
        1 => (3, 3, 3, 3000),
        2 => (4, 4, 4, 3000),
        _ => (4, 4, 6, 3500),
      };
      final cells = List.generate(rows * cols, (c) => c);
      final drawn = deterministicShuffle(cells, rng.nextUint32()).take(count).toList()..sort();
      final targets = (g.pool == 'daily' ? _memoryGridOverrides[id] : null) ?? drawn;
      result.add(
        _record(
          id: id,
          pool: g.pool,
          category: 'memory',
          difficulty: d,
          prompt: 'Remember where the stars are, then tap those $count tiles.',
          content: {
            'type': 'memory_grid',
            'rows': rows,
            'cols': cols,
            'targets': targets,
            'symbol': 'star',
            'displayMs': displayMs,
          },
          answerFormat: 'multi_select',
          accepted: targets.map((t) => '$t').toList(),
          explanation:
              'The stars were on tiles ${targets.map((t) => t + 1).join(', ')} '
              '(counting left to right, top to bottom).',
          timeLimitMs: 30000,
          parMs: 8000,
          rev: g.pool == 'daily' && _memoryGridOverrides.containsKey(id) ? 2 : 1,
        ),
      );
      if (g.dedupe && !_seenContent.add(_key(result.last))) {
        result.removeLast();
        if (++_redraws > 10000) throw StateError('Generator cannot find new content');
        i--; // Same content as an earlier item: draw again.
        continue;
      }
    }
  }
  return result;
}

// ---------------------------------------------------------- Number Logic --

/// Faiz's puzzle decisions (Phase 2 final review): difficulty labels only.
/// The draw still uses the original difficulty, so the numbers (and every
/// other item) stay the same; each bumps `rev`.
const _numberDifficultyOverrides = <String, int>{
  'num-000013': 1, // 2, 4, 8, 16: doubling is easy.
  'num-000027': 1, // 7 ? 4 = 28: one times-table fact, like num-000009.
  'num-000005': 2, // 9, 16, 25, 36: squares with larger numbers...
  'num-000011': 1, // ...than 4, 9, 16, 25 (labels swapped).
};

List<Map<String, Object?>> _numberLogic(_Pool g) {
  final rng = Mulberry32(g.seed('number'));
  final result = <Map<String, Object?>>[];
  int r(int min, int max) => min + rng.nextInt(max - min + 1);

  // Daily starts from an empty set (unchanged output); Practice also skips
  // every Daily prompt.
  final seenPrompts = g.dedupe ? _seenPrompts : <String>{};
  var redraws = 0;
  for (var i = 0; i < g.count; i++) {
    final d = g.difficulty(i);
    final id = g.id('num', i);
    late String type, prompt, explanation;
    late int answer;
    late List<int> near;
    var operatorOptions = <String>[];
    String? operatorAnswer;

    switch (i % 6) {
      case 0: // arithmetic / geometric / alternating sequence
        if (d == 1) {
          final a = r(2, 20), step = r(2, 9);
          final terms = List.generate(4, (k) => a + k * step);
          answer = a + 4 * step;
          prompt = '${terms.join(', ')}, ?';
          explanation = 'Each number is $step more than the one before.';
          near = [answer + step, answer - 1, answer + 1, answer - step];
        } else if (d == 2) {
          final a = r(2, 5), f = r(2, 3);
          final terms = List.generate(4, (k) => a * _pow(f, k));
          answer = a * _pow(f, 4);
          prompt = '${terms.join(', ')}, ?';
          explanation = 'Each number is multiplied by $f.';
          near = [answer + terms.last, answer - terms.last ~/ 2, answer + f, terms.last * (f + 1)];
        } else {
          final a = r(10, 30), up = r(5, 9), down = r(2, 4);
          final terms = <int>[a];
          for (var k = 1; k < 5; k++) {
            terms.add(terms.last + (k.isOdd ? up : -down));
          }
          answer = terms.last + up;
          prompt = '${terms.join(', ')}, ?';
          explanation = 'The steps alternate: +$up, −$down, +$up, …';
          near = [terms.last - down, answer + down, answer - 1, answer + up];
        }
        type = 'sequence';
      case 1: // growing differences
        final a = r(1, 10), first = r(1, 4), grow = d == 3 ? 3 : 2;
        final terms = <int>[a];
        var diff = first;
        for (var k = 1; k < 5; k++) {
          terms.add(terms.last + diff);
          diff += grow;
        }
        answer = terms.last + diff;
        prompt = '${terms.join(', ')}, ?';
        explanation =
            'The differences grow by $grow each time '
            '(+$first, +${first + grow}, +${first + 2 * grow}, …).';
        near = [answer - grow, answer + grow, answer + 1, terms.last + diff - grow * 2];
        type = 'sequence';
      case 2: // missing operator
        final ops = ['+', '−', '×', '÷'];
        late int x, y, z;
        late String op;
        while (true) {
          op = ops[rng.nextInt(4)];
          x = r(2, 12);
          y = r(2, 9);
          if (op == '÷') x = x * y;
          if (op == '−' && x <= y) x += y + 1;
          z = _apply(x, y, op)!;
          final matches = ops.where((o) => _apply(x, y, o) == z).length;
          if (matches == 1) break;
        }
        type = 'operator';
        prompt = '$x ? $y = $z. Which sign replaces "?"';
        operatorOptions = ops;
        operatorAnswer = op;
        explanation = '$x $op $y = $z.';
        answer = 0;
        near = const [];
      case 3: // arithmetic chain, left to right with precedence noted
        final a = r(3, 9), b = r(2, 9);
        final c = r(2, a * b - 1 < 12 ? a * b - 1 : 12);
        if (d < 3) {
          answer = a * b - c;
          prompt = '$a × $b − $c = ?';
          explanation = '$a × $b = ${a * b}, then ${a * b} − $c = $answer.';
          near = [answer + 2, answer - 2, a * (b - c).abs(), answer + 10];
        } else {
          answer = c + a * b;
          prompt = '$c + $a × $b = ?';
          explanation = 'Multiply first: $a × $b = ${a * b}, then add $c to get $answer.';
          near = [(c + a) * b, answer + a, answer - b, answer + 1];
        }
        type = 'chain';
      case 4: // squares / doubles plus one
        if (d == 3) {
          // Practice widens the ranges (Daily keeps its exact draws).
          final a = r(1, g.dedupe ? 9 : 4);
          final terms = <int>[a];
          for (var k = 1; k < 5; k++) {
            terms.add(terms.last * 2 + 1);
          }
          answer = terms.last * 2 + 1;
          prompt = '${terms.join(', ')}, ?';
          explanation = 'Each number is doubled, then 1 is added.';
          near = [terms.last * 2, answer + 2, answer - 2, terms.last * 2 + 3];
        } else {
          final start = r(1, g.dedupe ? 12 : 5);
          final terms = List.generate(4, (k) => _pow(start + k, 2));
          answer = _pow(start + 4, 2);
          prompt = '${terms.join(', ')}, ?';
          explanation =
              'These are square numbers: $start², ${start + 1}², … '
              'so next is ${start + 4}² = $answer.';
          near = [answer - 1, answer + 1, terms.last + (terms[3] - terms[2]), answer + start + 4];
        }
        type = 'sequence';
      default: // Fibonacci-style
        final a = r(1, 5), b = r(a, a + 4);
        final terms = <int>[a, b];
        while (terms.length < 5) {
          terms.add(terms[terms.length - 1] + terms[terms.length - 2]);
        }
        answer = terms[3] + terms[4];
        prompt = '${terms.join(', ')}, ?';
        explanation =
            'Each number is the sum of the two before it '
            '(${terms[3]} + ${terms[4]} = $answer).';
        near = [answer + 1, answer - 1, terms[4] + terms[2], answer + terms[1]];
        type = 'sequence';
    }

    if (!seenPrompts.add(prompt)) {
      if (++redraws > 10000) throw StateError('Number Logic templates exhausted at $id');
      i--; // Same puzzle as an earlier one: draw again with the next numbers.
      continue;
    }
    late List<String> options;
    late String accepted;
    final labelOverride = g.pool == 'daily' ? _numberDifficultyOverrides[id] : null;
    if (operatorAnswer != null) {
      options = operatorOptions;
      accepted = operatorAnswer;
    } else {
      final distractors = <int>{};
      for (final n in near) {
        if (n != answer && n > 0) distractors.add(n);
      }
      var bump = 3;
      while (distractors.length < 3) {
        if (answer + bump != answer) distractors.add(answer + bump);
        bump += 2;
      }
      options = deterministicShuffle(
        [answer, ...distractors.take(3)].map((n) => '$n').toList(),
        rng.nextUint32(),
      );
      accepted = '$answer';
    }
    result.add(
      _record(
        id: id,
        pool: g.pool,
        category: 'number_logic',
        difficulty: labelOverride ?? d,
        prompt: prompt,
        content: {'type': type},
        answerFormat: 'mcq',
        options: options,
        accepted: [accepted],
        explanation: explanation,
        timeLimitMs: 45000,
        parMs: 10000,
        rev: labelOverride == null ? 1 : 2,
      ),
    );
    if (g.dedupe && !_seenContent.add(_key(result.last))) {
      result.removeLast();
      if (++_redraws > 10000) throw StateError('Generator cannot find new content');
      i--; // Same content as an earlier item: draw again.
      continue;
    }
  }
  return result;
}

int _pow(int base, int exp) {
  var r = 1;
  for (var k = 0; k < exp; k++) {
    r *= base;
  }
  return r;
}

int? _apply(int x, int y, String op) => switch (op) {
  '+' => x + y,
  '−' => x - y,
  '×' => x * y,
  '÷' => x % y == 0 ? x ~/ y : null,
  _ => null,
};

// ----------------------------------------------------------- Odd One Out --

/// Faiz's puzzle decisions (Phase 2 final review): odd-000010 repeated
/// odd-000004 (a circle among arrows) and odd-000020 repeated odd-000016
/// (3 plus signs among 2s), only with the odd tile elsewhere. They get new
/// tiles of the same kind and difficulty. Applied after the draw so no other
/// item moves; each bumps `rev`.
const _oddOverrides = <String, (ShapeSpec, ShapeSpec, int, String)>{
  'odd-000010': (
    ShapeSpec(kind: ShapeKind.hexagon),
    ShapeSpec(kind: ShapeKind.heart),
    6,
    'is a heart; the others are hexagons',
  ),
  'odd-000020': (
    ShapeSpec(kind: ShapeKind.heart, count: 3),
    ShapeSpec(kind: ShapeKind.heart, count: 2),
    5,
    'has 2 shapes; the others have 3',
  ),
};

List<Map<String, Object?>> _oddOneOut(_Pool g) {
  final rng = Mulberry32(g.seed('odd'));
  final result = <Map<String, Object?>>[];
  final allKinds = ShapeKind.values;
  final rotating = allKinds.where((k) => k.isRotationSensitive).toList();

  for (var i = 0; i < g.count; i++) {
    final d = g.difficulty(i);
    final id = g.id('odd', i);
    final size = d == 1 ? 3 : (d == 2 && i.isEven ? 3 : 4);
    late ShapeSpec base, odd;
    late String how;

    // d1: different shape; d2: different fill or count; d3: rotation.
    final mode = d == 1 ? 0 : (d == 2 ? 1 + (i % 2) : 3);
    switch (mode) {
      case 0:
        final kinds = deterministicShuffle(allKinds, rng.nextUint32());
        base = ShapeSpec(kind: kinds[0], fill: ShapeFill.solid);
        odd = ShapeSpec(kind: kinds[1], fill: ShapeFill.solid);
        how = 'is ${_article(kinds[1].id)} ${kinds[1].id}; the others are ${kinds[0].id}s';
      case 1:
        final kind = allKinds[rng.nextInt(allKinds.length)];
        final fills = deterministicShuffle(ShapeFill.values, rng.nextUint32());
        base = ShapeSpec(kind: kind, fill: fills[0]);
        odd = ShapeSpec(kind: kind, fill: fills[1]);
        how = 'is ${_fillWord(fills[1])}; the others are ${_fillWord(fills[0])}';
      case 2:
        final kind = allKinds[rng.nextInt(allKinds.length)];
        final counts = deterministicShuffle(const [1, 2, 3], rng.nextUint32());
        base = ShapeSpec(kind: kind, count: counts[0]);
        odd = ShapeSpec(kind: kind, count: counts[1]);
        how =
            'has ${counts[1]} ${counts[1] == 1 ? 'shape' : 'shapes'}; '
            'the others have ${counts[0]}';
      default:
        final kind = rotating[rng.nextInt(rotating.length)];
        final baseRot = 90 * rng.nextInt(4);
        final oddRot = (baseRot + 90 * (1 + rng.nextInt(3))) % 360;
        base = ShapeSpec(kind: kind, rotation: baseRot);
        odd = ShapeSpec(kind: kind, rotation: oddRot);
        how = 'points ${_dir(oddRot)}; the others point ${_dir(baseRot)}';
    }
    var oddIndex = rng.nextInt(size * size);
    final override = g.pool == 'daily' ? _oddOverrides[id] : null;
    if (override != null) (base, odd, oddIndex, how) = override;
    final cells = [for (var c = 0; c < size * size; c++) (c == oddIndex ? odd : base).toJson()];
    result.add(
      _record(
        id: id,
        pool: g.pool,
        category: 'odd_one_out',
        difficulty: d,
        prompt: 'Which tile is different from all the others?',
        content: {'type': 'odd_one_out', 'size': size, 'cells': cells},
        answerFormat: 'single_tap',
        accepted: ['$oddIndex'],
        explanation: 'Tile ${oddIndex + 1} $how.',
        timeLimitMs: 30000,
        parMs: 6000,
        rev: override == null ? 1 : 2,
      ),
    );
    if (g.dedupe && !_seenContent.add(_key(result.last))) {
      result.removeLast();
      if (++_redraws > 10000) throw StateError('Generator cannot find new content');
      i--; // Same content as an earlier item: draw again.
      continue;
    }
  }
  return result;
}

String _article(String word) => 'aeiou'.contains(word[0]) ? 'an' : 'a';

String _fillWord(ShapeFill f) => switch (f) {
  ShapeFill.solid => 'solid',
  ShapeFill.outline => 'outlined',
  ShapeFill.striped => 'striped',
};

String _dir(int rotation) => switch (rotation) {
  90 => 'right',
  180 => 'down',
  270 => 'left',
  _ => 'up',
};

// ----------------------------------------------------------------- Logic --

List<Map<String, Object?>> _logic(_Pool g, String path) {
  final source = jsonDecode(File(path).readAsStringSync()) as Map<String, Object?>;
  return [
    for (final item in (source['items'] as List).cast<Map<String, Object?>>())
      _record(
        id: item['id'] as String,
        pool: g.pool,
        category: 'logic',
        difficulty: item['difficulty'] as int,
        prompt: item['prompt'] as String,
        content: const {'type': 'text'},
        answerFormat: 'mcq',
        options: List<String>.from(item['options'] as List),
        accepted: List<String>.from(item['accepted'] as List),
        explanation: item['explanation'] as String,
        timeLimitMs: 60000,
        parMs: 15000,
        rev: (item['rev'] as int?) ?? 1,
      ),
  ];
}

// -------------------------------------------------------------- Reaction --

List<Map<String, Object?>> _reaction(_Pool g) {
  final rng = Mulberry32(g.seed('reaction'));
  const targets = [ShapeKind.star, ShapeKind.circle, ShapeKind.diamond, ShapeKind.heart];
  return [
    for (var i = 0; i < g.count; i++)
      () {
        final d = g.difficulty(i);
        // Wider delay ranges are harder to anticipate.
        final (min, max) = switch (d) {
          1 => (1500, 2500),
          2 => (1200, 2800),
          _ => (1000, 3000),
        };
        final delays = List.generate(5, (_) => min + 50 * rng.nextInt((max - min) ~/ 50 + 1));
        final target = targets[i % targets.length];
        return _record(
          id: g.id('rea', i),
          pool: g.pool,
          category: 'reaction',
          difficulty: d,
          prompt: 'Tap as soon as the ${target.id} appears. Don\'t tap early!',
          content: {'type': 'reaction', 'trials': 5, 'delaysMs': delays, 'target': target.id},
          answerFormat: 'reaction',
          accepted: const [],
          explanation:
              'Your score comes from your median reaction time over valid taps. '
              'Taps before the ${target.id} appears, or after 1 second, do not count.',
          timeLimitMs: 800,
          parMs: 250,
        );
      }(),
  ];
}
