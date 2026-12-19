import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

const v = PuzzleValidator();

List<String> issuesFor(Map<String, Object?> json) =>
    v.validatePuzzle(Puzzle.fromJson(json)).map((i) => i.message).toList();

Map<String, Object?> oddJson({
  List<Map<String, Object?>>? cells,
  List<String> accepted = const ['4'],
}) => {
  ...mcqJson(id: 'odd-000001', category: 'odd_one_out'),
  'answerFormat': 'single_tap',
  'options': <String>[],
  'accepted': accepted,
  'timeLimitMs': 30000,
  'parMs': 6000,
  'content': {
    'type': 'odd_one_out',
    'size': 3,
    'cells':
        cells ??
        [
          for (var i = 0; i < 9; i++)
            {'shape': i == 4 ? 'star' : 'circle', 'rotation': 0, 'fill': 'solid', 'count': 1},
        ],
  },
};

Map<String, Object?> memJson({List<int> targets = const [0, 4, 8], int rows = 3, int cols = 3}) => {
  ...mcqJson(id: 'mem-000001', category: 'memory'),
  'answerFormat': 'multi_select',
  'options': <String>[],
  'accepted': [for (final t in targets) '$t'],
  'timeLimitMs': 30000,
  'parMs': 8000,
  'content': {
    'type': 'memory_grid',
    'rows': rows,
    'cols': cols,
    'targets': targets,
    'symbol': 'star',
    'displayMs': 3000,
  },
};

void main() {
  test('the shipped bank passes validation', () {
    final bank = loadBundledBank(); // throws InvalidBankException otherwise
    expect(v.validateBank(bank), isEmpty);
    for (final c in PuzzleCategory.values) {
      expect(bank.playable(c, PuzzlePool.daily).length, greaterThanOrEqualTo(30), reason: c.id);
      for (final d in [1, 2, 3]) {
        expect(
          bank.playable(c, PuzzlePool.daily).where((p) => p.difficulty == d),
          isNotEmpty,
          reason: '${c.id} difficulty $d',
        );
      }
    }
  });

  test('the same puzzle under two ids fails (any pool)', () {
    final bank = PuzzleBank.fromJson({
      'schemaVersion': 1,
      'bankVersion': 't',
      'puzzles': [
        memJson(),
        {...memJson(), 'id': 'mem-000002', 'pool': 'practice', 'explanation': 'Other words.'},
        {
          ...memJson(targets: const [1, 4, 8]),
          'id': 'mem-000003',
        },
      ],
    });
    final issues = v.validateBank(bank);
    expect(
      issues.map((i) => (i.puzzleId, i.message)),
      contains(('mem-000002', 'same content as mem-000001')),
    );
    expect(issues.where((i) => i.puzzleId == 'mem-000003'), isEmpty);
  });

  test('Daily: the same odd-one-out tiles with the odd tile moved fail', () {
    List<Map<String, Object?>> grid(int odd, String oddShape) => [
      for (var i = 0; i < 9; i++)
        {'shape': i == odd ? oddShape : 'circle', 'rotation': 0, 'fill': 'solid', 'count': 1},
    ];
    Map<String, Object?> puzzle(String id, int odd, String shape, String pool) => {
      ...oddJson(cells: grid(odd, shape), accepted: ['$odd']),
      'id': id,
      'pool': pool,
    };
    PuzzleBank bank(String pool) => PuzzleBank.fromJson({
      'schemaVersion': 1,
      'bankVersion': 't',
      'puzzles': [
        puzzle('odd-000001', 4, 'star', pool),
        puzzle('odd-000002', 7, 'star', pool), // same tiles, odd tile moved
        puzzle('odd-000003', 2, 'heart', pool), // different odd tile: fine
      ],
    });
    final daily = v.validateBank(bank('daily')).map((i) => (i.puzzleId, i.message)).toList();
    expect(daily, contains(('odd-000002', 'same tiles as odd-000001 (only the odd tile moved)')));
    expect(daily.where((i) => i.$1 == 'odd-000003'), isEmpty);
    // Not applied to the Practice bank (documented near-repeats there).
    final practice = v.validateBank(bank('practice'), requiredPool: PuzzlePool.practice);
    expect(practice.where((i) => i.message.startsWith('same tiles')), isEmpty);
  });

  test('the shipped Daily bank has no odd-one-out near-repeats', () {
    final keys = <String>{};
    for (final p in loadBundledBank().puzzles) {
      final k = PuzzleValidator.oddOneOutTilesKey(p);
      if (k != null) expect(keys.add(k), isTrue, reason: p.id);
    }
    expect(keys, hasLength(30));
  });

  test('valid fixtures pass', () {
    expect(issuesFor(mcqJson()), isEmpty);
    expect(issuesFor(oddJson()), isEmpty);
    expect(issuesFor(memJson()), isEmpty);
  });

  test('duplicate ids', () {
    final bank = PuzzleBank.fromJson({
      'schemaVersion': 1,
      'bankVersion': 't',
      'puzzles': [mcqJson(), mcqJson()],
    });
    expect(v.validateBank(bank).map((i) => i.message), contains('duplicate id'));
  });

  test(
    'missing accepted',
    () => expect(issuesFor(mcqJson(accepted: [])), contains('missing accepted answer')),
  );
  test(
    'accepted not in options',
    () => expect(issuesFor(mcqJson(accepted: ['9'])), contains('accepted answer not in options')),
  );
  test(
    'more than one correct option',
    () =>
        expect(issuesFor(mcqJson(accepted: ['1', '2'])), contains('more than one correct option')),
  );
  test(
    'duplicate options',
    () => expect(
      issuesFor(mcqJson(options: ['1', '1', '2'], accepted: ['2'])),
      contains('duplicate options'),
    ),
  );
  test(
    'par ≥ limit',
    () => expect(issuesFor(mcqJson(parMs: 45000)), contains('parMs must be < timeLimitMs')),
  );
  test(
    'missing explanation',
    () => expect(issuesFor(mcqJson(explanation: ' ')), contains('missing explanation')),
  );
  test(
    'prompt too long',
    () => expect(issuesFor(mcqJson(prompt: 'x' * 121)), contains('prompt longer than 120 chars')),
  );
  test(
    'bad difficulty',
    () => expect(issuesFor(mcqJson(difficulty: 4)), contains('difficulty must be 1–3')),
  );

  test('unknown category / format / content fail to parse', () {
    expect(() => Puzzle.fromJson(mcqJson(category: 'trivia')), throwsFormatException);
    expect(() => Puzzle.fromJson({...mcqJson(), 'answerFormat': 'essay'}), throwsFormatException);
    expect(() => Puzzle.fromJson(mcqJson(content: {'type': 'riddle'})), throwsFormatException);
  });

  test('content not allowed for category', () {
    expect(
      issuesFor(mcqJson(category: 'logic', id: 'log-000001')),
      contains('content type "sequence" not allowed for logic'),
    );
  });

  test('odd-one-out with zero odd items', () {
    final cells = [
      for (var i = 0; i < 9; i++) {'shape': 'circle'},
    ];
    expect(issuesFor(oddJson(cells: cells)), contains('grid must have exactly one odd item'));
  });

  test('odd-one-out with two odd items', () {
    final cells = [
      for (var i = 0; i < 9; i++) {'shape': i == 1 || i == 2 ? 'star' : 'circle'},
    ];
    expect(issuesFor(oddJson(cells: cells)), contains('grid must have exactly one odd item'));
  });

  test('odd-one-out rotation of a symmetric shape is not a difference', () {
    final cells = [
      for (var i = 0; i < 9; i++) {'shape': 'square', 'rotation': i == 4 ? 90 : 0},
    ];
    expect(issuesFor(oddJson(cells: cells)), contains('grid must have exactly one odd item'));
  });

  test('odd-one-out accepted index must be the odd cell', () {
    expect(issuesFor(oddJson(accepted: ['3'])), contains('accepted 3 is not the odd cell (4)'));
  });

  test('memory targets exceeding grid size', () {
    expect(
      issuesFor(memJson(rows: 2, cols: 2, targets: [0, 1, 2, 3, 3])),
      containsAll(['more targets than cells', 'duplicate targets']),
    );
    expect(issuesFor(memJson(targets: [0, 9])), contains('target out of range'));
  });

  test('reaction must use fixed par/limit and 5 trials', () {
    final json = {
      ...mcqJson(id: 'rea-000001', category: 'reaction'),
      'answerFormat': 'reaction',
      'options': <String>[],
      'accepted': <String>[],
      'timeLimitMs': 900,
      'parMs': 250,
      'content': {
        'type': 'reaction',
        'delaysMs': [1000, 2000, 500],
        'target': 'star',
      },
    };
    final issues = issuesFor(json);
    expect(issues, contains('reaction needs exactly 5 trials'));
    expect(issues, contains('reaction delays must be 1000–3000 ms'));
    expect(issues, contains('reaction must use timeLimitMs 800 and parMs 250'));
  });

  test('bank with unsupported schema version is rejected', () {
    expect(
      () => PuzzleBank.fromJson({'schemaVersion': 2, 'bankVersion': 'x', 'puzzles': []}),
      throwsFormatException,
    );
  });
}
