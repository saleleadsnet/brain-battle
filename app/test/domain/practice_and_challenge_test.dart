import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:brain_battle/data/bank/puzzle_bank_loader.dart';
import 'package:brain_battle/domain/challenge_code.dart';
import 'package:brain_battle/domain/challenge_selection.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/hints.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/domain/practice.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final daily = loadBundledBank();
  final practice = loadBundledPracticeBank(daily);
  final dailyIds = {for (final p in daily.puzzles) p.id};
  final practiceIds = {for (final p in practice.puzzles) p.id};

  group('Practice bank', () {
    test('has at least 60 approved Practice puzzles per category (GDD target)', () {
      for (final c in PuzzleCategory.values) {
        expect(practice.playable(c, PuzzlePool.practice).length, greaterThanOrEqualTo(60));
      }
      expect(practice.puzzles.every((p) => p.pool == PuzzlePool.practice), isTrue);
      expect(practice.majorVersion, 1);
    });

    test('shares no ids and no content with the Daily bank', () {
      expect(dailyIds.intersection(practiceIds), isEmpty);
      final dailyKeys = {for (final p in daily.puzzles) PuzzleValidator.contentKey(p)};
      for (final p in practice.puzzles) {
        expect(dailyKeys.contains(PuzzleValidator.contentKey(p)), isFalse, reason: p.id);
      }
      expect(const PuzzleValidator().validateCrossBank(daily, practice), isEmpty);
    });

    test('the loader rejects a Practice bank that copies a Daily puzzle', () {
      final raw = jsonDecode(File('assets/puzzles/practice_v1.json').readAsStringSync()) as Map;
      final copy = Map<String, Object?>.from(
        (jsonDecode(File('assets/puzzles/bank_v1.json').readAsStringSync()) as Map)['puzzles'][0]
            as Map,
      )..['pool'] = 'practice';
      (raw['puzzles'] as List).add(copy);
      expect(
        () => PuzzleBankLoader.parseAndValidatePractice(jsonEncode(raw), daily),
        throwsA(isA<InvalidBankException>()),
      );
    });

    test('a Daily bank cannot be loaded as the Practice bank', () {
      expect(
        () => PuzzleBankLoader.parseAndValidatePractice(
          File('assets/puzzles/bank_v1.json').readAsStringSync(),
          daily,
        ),
        throwsA(isA<InvalidBankException>()),
      );
    });
  });

  group('selectPracticePuzzles', () {
    test('category mode gives five distinct puzzles of that category', () {
      for (final c in PuzzleCategory.values) {
        final picked = selectPracticePuzzles(
          practice,
          category: c,
          playCounts: const {},
          random: Random(1),
        );
        expect(picked, hasLength(practiceSessionLength));
        expect(picked.map((p) => p.id).toSet(), hasLength(practiceSessionLength));
        expect(picked.every((p) => p.category == c), isTrue);
        expect(picked.every((p) => p.pool == PuzzlePool.practice), isTrue);
      }
    });

    test('Mixed mode gives one puzzle per category', () {
      final picked = selectPracticePuzzles(practice, playCounts: const {}, random: Random(2));
      expect(picked.map((p) => p.category).toSet(), PuzzleCategory.values.toSet());
    });

    test('never returns a Daily puzzle, whatever the random seed', () {
      for (var seed = 0; seed < 200; seed++) {
        final picked = [
          ...selectPracticePuzzles(practice, playCounts: const {}, random: Random(seed)),
          for (final c in PuzzleCategory.values)
            ...selectPracticePuzzles(
              practice,
              category: c,
              playCounts: const {},
              random: Random(seed),
            ),
        ];
        expect(picked.any((p) => dailyIds.contains(p.id)), isFalse);
      }
    });

    test('least-played puzzles come first, so a pool is used up before repeats', () {
      final counts = <String, int>{};
      final seen = <String>{};
      final pool = practice.playable(PuzzleCategory.logic, PuzzlePool.practice);
      final sessions = pool.length ~/ practiceSessionLength;
      for (var i = 0; i < sessions; i++) {
        final picked = selectPracticePuzzles(
          practice,
          category: PuzzleCategory.logic,
          playCounts: counts,
          random: Random(i),
        );
        for (final p in picked) {
          expect(seen.add(p.id), isTrue, reason: 'repeat of ${p.id} in session $i');
          counts[p.id] = (counts[p.id] ?? 0) + 1;
        }
      }
      expect(seen, hasLength(sessions * practiceSessionLength));
    });
  });

  group('Practice XP', () {
    test('5 XP per puzzle, capped at 100 per day', () {
      expect(practiceXpForDay(0), 0);
      expect(practiceXpForDay(1), 5);
      expect(practiceXpForDay(19), 95);
      expect(practiceXpForDay(20), 100);
      expect(practiceXpForDay(21), 100);
      expect(practiceXpForDay(500), practiceXpDailyCap);
    });
  });

  group('hints', () {
    test('every Practice puzzle except Reaction has a hint that keeps the answer', () {
      for (final p in practice.puzzles) {
        final hint = hintFor(p);
        if (p.category == PuzzleCategory.reaction) {
          expect(hint, isNull);
          continue;
        }
        expect(hint, isNotNull, reason: p.id);
        switch (hint!) {
          case RemoveOptionHint(:final option):
            expect(p.accepted.contains(option), isFalse, reason: p.id);
            expect(p.options.contains(option), isTrue, reason: p.id);
          case RevealCellHint(:final cell):
            expect((p.content as MemoryGridContent).targets.contains(cell), isTrue);
          case OddRowHint(:final row):
            final c = p.content as OddOneOutContent;
            expect(c.computeOddIndex()! ~/ c.size, row);
        }
        expect(hint.message, isNotEmpty);
        expect(identical(hintFor(p).runtimeType, hint.runtimeType), isTrue);
      }
    });

    test('using a hint sets the speed bonus to zero but keeps the base score', () {
      final p = practice.playable(PuzzleCategory.logic, PuzzlePool.practice).first;
      final fast = evaluatePuzzle(
        puzzle: p,
        answer: ChoiceAnswer(p.accepted.first),
        answerTimeMs: 1000,
      );
      expect(fast.score.speed, greaterThan(0));
      final hinted = fast.withoutSpeedBonus();
      expect(hinted.score.speed, 0);
      expect(hinted.score.base, fast.score.base);
      expect(hinted.score.total, fast.score.base);
    });
  });

  group('challenge selection', () {
    for (final file in ['challenge_codes_v1.json', 'challenge_codes_v2.json']) {
      final v = vectors(file);

      test('$file names the bundled Practice bank', () {
        expect(v['practiceBankVersion'], practice.bankVersion);
        expect(v['practiceMajorVersion'], practice.majorVersion);
      });

      test('$file: same code gives the same five puzzles as the Python reference', () {
        for (final c in (v['selection']! as List).cast<Map<String, Object?>>()) {
          final code = ChallengeCode.parse(c['code']! as String);
          expect(selectChallengePuzzles(practice, code).map((p) => p.id).toList(), c['puzzleIds']);
        }
      });
    }

    test('a version-1 and a version-2 code with the same seed pick independently', () {
      final v1 = ChallengeCode(version: 1, bankMajor: 1, seed: 123456);
      final v2 = ChallengeCode(bankMajor: 1, seed: 123456);
      expect(
        selectChallengePuzzles(practice, v1).map((p) => p.id),
        isNot(selectChallengePuzzles(practice, v2).map((p) => p.id)),
      );
    });

    test('is deterministic, uses the Daily category order and only Practice puzzles', () {
      final rng = Random(5);
      for (var i = 0; i < 500; i++) {
        final code = ChallengeCode(bankMajor: 1, seed: rng.nextInt(maxSeed + 1));
        final a = selectChallengePuzzles(practice, code);
        final b = selectChallengePuzzles(loadBundledPracticeBank(daily), code);
        expect(a.map((p) => p.id), b.map((p) => p.id));
        expect(a.map((p) => p.category).toList(), dailyCategoryOrder);
        expect(a.any((p) => dailyIds.contains(p.id)), isFalse);
        expect(a.every((p) => p.pool == PuzzlePool.practice), isTrue);
      }
    });

    test('a code from a newer bank needs an app update', () {
      final newer = ChallengeCode(bankMajor: practice.majorVersion + 1, seed: 1);
      expect(challengeAvailability(newer, practice), ChallengeAvailability.needsUpdate);
      expect(() => selectChallengePuzzles(practice, newer), throwsStateError);
      expect(
        challengeAvailability(ChallengeCode(bankMajor: 1, seed: 1), practice),
        ChallengeAvailability.ok,
      );
    });

    test('puzzles added in a later major never change older codes', () {
      final raw = jsonDecode(File('assets/puzzles/practice_v1.json').readAsStringSync()) as Map;
      final puzzles = (raw['puzzles'] as List).cast<Map<String, Object?>>();
      // Simulate bank major 2: one extra puzzle per category, sinceMajor 2.
      final extra = [
        for (final c in PuzzleCategory.values)
          Map<String, Object?>.from(puzzles.firstWhere((p) => p['category'] == c.id))
            ..['id'] =
                '${(puzzles.firstWhere((p) => p['category'] == c.id)['id']! as String).substring(0, 4)}-900000'
            ..['sinceMajor'] = 2,
      ];
      final v2 = PuzzleBank.fromJson({
        ...Map<String, Object?>.from(raw),
        'majorVersion': 2,
        'puzzles': [...puzzles, ...extra],
      });
      final rng = Random(9);
      for (var i = 0; i < 200; i++) {
        final old = ChallengeCode(bankMajor: 1, seed: rng.nextInt(maxSeed + 1));
        expect(
          selectChallengePuzzles(v2, old).map((p) => p.id),
          selectChallengePuzzles(practice, old).map((p) => p.id),
        );
      }
      expect(
        challengePool(v2, PuzzleCategory.memory, 2).length,
        challengePool(v2, PuzzleCategory.memory, 1).length + 1,
      );
    });
  });
}
