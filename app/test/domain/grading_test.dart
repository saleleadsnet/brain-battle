import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final bank = loadBundledBank();
  Puzzle first(PuzzleCategory c) => bank.playable(c, PuzzlePool.daily).first;

  group('MCQ', () {
    final p = first(PuzzleCategory.numberLogic);
    test('correct option grades 1/1, others 0, null 0', () {
      expect(gradeAnswer(p, ChoiceAnswer(p.accepted.single)).isFullyCorrect, isTrue);
      final wrong = p.options.firstWhere((o) => o != p.accepted.single);
      expect(gradeAnswer(p, ChoiceAnswer(wrong)).isWrong, isTrue);
      expect(gradeAnswer(p, null).isWrong, isTrue);
    });
  });

  group('Odd one out', () {
    final p = first(PuzzleCategory.oddOneOut);
    final odd = int.parse(p.accepted.single);
    test('tapping the odd tile is correct', () {
      expect(gradeAnswer(p, TapAnswer(odd)).isFullyCorrect, isTrue);
      expect(gradeAnswer(p, TapAnswer(odd == 0 ? 1 : 0)).isWrong, isTrue);
    });
  });

  group('Memory grid partial credit', () {
    final p = bank
        .playable(PuzzleCategory.memory, PuzzlePool.daily)
        .firstWhere((p) => p.answerFormat == AnswerFormat.multiSelect);
    final targets = p.accepted.map(int.parse).toList();
    final empties = [for (var i = 0; i < 25; i++) i].where((i) => !targets.contains(i)).toList();

    test('all targets → full credit', () {
      final g = gradeAnswer(p, MultiSelectAnswer(targets.toSet()));
      expect((g.cNum, g.cDen), (targets.length, targets.length));
    });

    test('wrong taps subtract, floored at zero', () {
      final g = gradeAnswer(p, MultiSelectAnswer({targets[0], targets[1], empties[0]}));
      expect(g.cNum, 1);
      final none = gradeAnswer(p, MultiSelectAnswer({empties[0], empties[1]}));
      expect(none.cNum, 0);
    });
  });

  group('Reaction', () {
    final p = first(PuzzleCategory.reaction);

    test('median of valid trials; false starts and misses excluded', () {
      final g = gradeAnswer(p, const ReactionAnswer([300, null, 250, 1200, 40]));
      // valid: 300, 250 → c = 2/5, median floor((250+300)/2) = 275
      expect((g.cNum, g.cDen, g.timeOverrideMs), (2, 5, 275));
    });

    test('evaluatePuzzle uses median with P=250, L=800', () {
      final o = evaluatePuzzle(
        puzzle: p,
        answer: const ReactionAnswer([250, 250, 250, 250, 250]),
        answerTimeMs: 99999,
      );
      expect(o.score.total, 200);
      expect(o.timeMs, 250);
    });

    test('no valid taps scores zero', () {
      final o = evaluatePuzzle(
        puzzle: p,
        answer: const ReactionAnswer([null, null, null, null, null]),
        answerTimeMs: 0,
      );
      expect(o.score.total, 0);
    });
  });

  test('timeout scores zero even with a correct answer', () {
    final p = first(PuzzleCategory.logic);
    final o = evaluatePuzzle(
      puzzle: p,
      answer: ChoiceAnswer(p.accepted.single),
      answerTimeMs: p.timeLimitMs,
      timedOut: true,
    );
    expect(o.score.total, 0);
    expect(o.isFullyCorrect, isFalse);
  });

  test('answers round-trip through JSON', () {
    for (final a in <PlayerAnswer>[
      const ChoiceAnswer('x'),
      const MultiSelectAnswer({3, 1}),
      const TapAnswer(4),
      const ReactionAnswer([300, null]),
    ]) {
      expect(PlayerAnswer.fromJson(a.toJson()).toJson(), a.toJson());
    }
  });
}
