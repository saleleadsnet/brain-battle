// Authoring-time puzzle bank generator (GDD §2 "Content strategy").
//
// Run from app/:  dart run tool/generate_bank.dart
//
// Produces assets/puzzles/bank_v1.json from:
//   * ../content/logic_v1.json      hand-written Logical Reasoning items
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
import 'package:brain_battle/domain/models/shape_spec.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';

const bankVersion = '2026.12.0';
const perCategory = 30;

void main(List<String> args) {
  final puzzles = <Map<String, Object?>>[
    ..._memory(),
    ..._numberLogic(),
    ..._oddOneOut(),
    ..._logic(),
    ..._reaction(),
  ];
  final bankJson = {'schemaVersion': 1, 'bankVersion': bankVersion, 'puzzles': puzzles};

  final bank = PuzzleBank.fromJson(bankJson);
  final issues = const PuzzleValidator().validateBank(bank);
  if (issues.isNotEmpty) {
    stderr.writeln('Generated bank is invalid:');
    for (final i in issues) {
      stderr.writeln('  $i');
    }
    exitCode = 1;
    return;
  }
  final out = File('assets/puzzles/bank_v1.json');
  out.writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(bankJson)}\n');
  stdout.writeln('Wrote ${puzzles.length} puzzles to ${out.path} (bank $bankVersion)');
}

Map<String, Object?> _record({
  required String id,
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
  'pool': 'daily',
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

List<Map<String, Object?>> _memory() {
  final rng = Mulberry32(fnv1a32('gen|memory|$bankVersion'));
  final result = <Map<String, Object?>>[];
  for (var i = 0; i < perCategory; i++) {
    final d = _difficulty(i);
    final id = 'mem-${(i + 1).toString().padLeft(6, '0')}';
    // Two of every five items are sequences, the rest grids.
    if (i % 5 == 1 || i % 5 == 3) {
      final length = 3 + d; // 4, 5, 6
      final pool = deterministicShuffle(_memorySymbols, rng.nextUint32());
      final items = pool.take(length).toList();
      final ask = 1 + rng.nextInt(length);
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
        ),
      );
    } else {
      final (rows, cols, count, displayMs) = switch (d) {
        1 => (3, 3, 3, 3000),
        2 => (4, 4, 4, 3000),
        _ => (4, 4, 6, 3500),
      };
      final cells = List.generate(rows * cols, (c) => c);
      final drawn = deterministicShuffle(cells, rng.nextUint32()).take(count).toList()..sort();
      final targets = _memoryGridOverrides[id] ?? drawn;
      result.add(
        _record(
          id: id,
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
          rev: _memoryGridOverrides.containsKey(id) ? 2 : 1,
        ),
      );
    }
  }
  return result;
}

// ---------------------------------------------------------- Number Logic --

List<Map<String, Object?>> _numberLogic() {
  final rng = Mulberry32(fnv1a32('gen|number|$bankVersion'));
  final result = <Map<String, Object?>>[];
  int r(int min, int max) => min + rng.nextInt(max - min + 1);

  final seenPrompts = <String>{};
  for (var i = 0; i < perCategory; i++) {
    final d = _difficulty(i);
    final id = 'num-${(i + 1).toString().padLeft(6, '0')}';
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
          final a = r(1, 4);
          final terms = <int>[a];
          for (var k = 1; k < 5; k++) {
            terms.add(terms.last * 2 + 1);
          }
          answer = terms.last * 2 + 1;
          prompt = '${terms.join(', ')}, ?';
          explanation = 'Each number is doubled, then 1 is added.';
          near = [terms.last * 2, answer + 2, answer - 2, terms.last * 2 + 3];
        } else {
          final start = r(1, 5);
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
      i--; // Same puzzle as an earlier one: draw again with the next numbers.
      continue;
    }
    late List<String> options;
    late String accepted;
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
        category: 'number_logic',
        difficulty: d,
        prompt: prompt,
        content: {'type': type},
        answerFormat: 'mcq',
        options: options,
        accepted: [accepted],
        explanation: explanation,
        timeLimitMs: 45000,
        parMs: 10000,
      ),
    );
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

List<Map<String, Object?>> _oddOneOut() {
  final rng = Mulberry32(fnv1a32('gen|odd|$bankVersion'));
  final result = <Map<String, Object?>>[];
  final allKinds = ShapeKind.values;
  final rotating = allKinds.where((k) => k.isRotationSensitive).toList();

  for (var i = 0; i < perCategory; i++) {
    final d = _difficulty(i);
    final id = 'odd-${(i + 1).toString().padLeft(6, '0')}';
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
    final oddIndex = rng.nextInt(size * size);
    final cells = [for (var c = 0; c < size * size; c++) (c == oddIndex ? odd : base).toJson()];
    result.add(
      _record(
        id: id,
        category: 'odd_one_out',
        difficulty: d,
        prompt: 'Which tile is different from all the others?',
        content: {'type': 'odd_one_out', 'size': size, 'cells': cells},
        answerFormat: 'single_tap',
        accepted: ['$oddIndex'],
        explanation: 'Tile ${oddIndex + 1} $how.',
        timeLimitMs: 30000,
        parMs: 6000,
      ),
    );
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

List<Map<String, Object?>> _logic() {
  final source =
      jsonDecode(File('../content/logic_v1.json').readAsStringSync()) as Map<String, Object?>;
  return [
    for (final item in (source['items'] as List).cast<Map<String, Object?>>())
      _record(
        id: item['id'] as String,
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

List<Map<String, Object?>> _reaction() {
  final rng = Mulberry32(fnv1a32('gen|reaction|$bankVersion'));
  const targets = [ShapeKind.star, ShapeKind.circle, ShapeKind.diamond, ShapeKind.heart];
  return [
    for (var i = 0; i < perCategory; i++)
      () {
        final d = _difficulty(i);
        // Wider delay ranges are harder to anticipate.
        final (min, max) = switch (d) {
          1 => (1500, 2500),
          2 => (1200, 2800),
          _ => (1000, 3000),
        };
        final delays = List.generate(5, (_) => min + 50 * rng.nextInt((max - min) ~/ 50 + 1));
        final target = targets[i % targets.length];
        return _record(
          id: 'rea-${(i + 1).toString().padLeft(6, '0')}',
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
