import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final bank = loadBundledBank();

  test('matches the shared selection vectors (independent reference)', () {
    final v = vectors('daily_selection_v1.json');
    expect(v['bankVersion'], bank.bankVersion);
    for (final c in (v['cases'] as List).cast<Map<String, Object?>>()) {
      final ids = selectDailyPuzzles(bank, c['dateKey'] as String).map((p) => p.id).toList();
      expect(ids, c['puzzleIds'], reason: '${c['dateKey']}');
    }
  });

  test('same date gives the same five, one per category in fixed order', () {
    final a = selectDailyPuzzles(bank, '2027-02-10');
    final b = selectDailyPuzzles(bank, '2027-02-10');
    expect(a.map((p) => p.id), b.map((p) => p.id));
    expect(a.map((p) => p.category), dailyCategoryOrder);
  });

  test('consecutive dates give different sets', () {
    final a = selectDailyPuzzles(bank, '2027-02-10').map((p) => p.id).toList();
    final b = selectDailyPuzzles(bank, '2027-02-11').map((p) => p.id).toList();
    expect(a, isNot(equals(b)));
  });

  test('picked puzzles respect the weekday difficulty band', () {
    var day = '2027-01-04'; // Monday
    for (var i = 0; i < 28; i++) {
      final band = difficultyBandFor(day);
      for (final p in selectDailyPuzzles(bank, day)) {
        expect(band.contains(p.difficulty), isTrue, reason: '$day ${p.id}');
      }
      day = nextDateKey(day);
    }
  });

  test('weekday bands follow GDD §2', () {
    expect(difficultyBandFor('2027-01-04'), {1, 2}); // Mon
    expect(difficultyBandFor('2027-01-05'), {1, 2}); // Tue
    expect(difficultyBandFor('2027-01-06'), {2}); // Wed
    expect(difficultyBandFor('2027-01-07'), {2}); // Thu
    expect(difficultyBandFor('2027-01-08'), {2, 3}); // Fri
    expect(difficultyBandFor('2027-01-10'), {2, 3}); // Sun
  });

  test('no repeats until a pool is exhausted (single-difficulty pool)', () {
    final p = bank.puzzles.first;
    final synthetic = PuzzleBank(
      schemaVersion: 1,
      bankVersion: 'test',
      puzzles: [
        for (final cat in PuzzleCategory.values)
          for (var i = 0; i < 12; i++)
            Puzzle(
              id: '${cat.id.substring(0, 3)}-${i.toString().padLeft(6, '0')}',
              category: cat,
              pool: PuzzlePool.daily,
              difficulty: 2, // in every weekday band
              locale: 'en',
              status: PuzzleStatus.approved,
              prompt: p.prompt,
              content: p.content,
              answerFormat: p.answerFormat,
              options: p.options,
              accepted: p.accepted,
              explanation: p.explanation,
              timeLimitMs: p.timeLimitMs,
              parMs: p.parMs,
              rev: 1,
            ),
      ],
    );
    var day = '2027-01-01';
    final seen = <String>{};
    for (var i = 0; i < 12; i++) {
      seen.add(selectDailyPuzzles(synthetic, day).first.id);
      day = nextDateKey(day);
    }
    expect(seen.length, 12);
    // Day 12 wraps around to the day-0 puzzle.
    expect(
      selectDailyPuzzles(synthetic, day).first.id,
      selectDailyPuzzles(synthetic, '2027-01-01').first.id,
    );
  });

  test('falls back to the whole pool when the band is empty', () {
    final easyOnly = PuzzleBank(
      schemaVersion: 1,
      bankVersion: bank.bankVersion,
      puzzles: [
        for (final p in bank.puzzles)
          if (p.difficulty == 1) p,
      ],
    );
    // Wednesday band is {2}; no difficulty-2 puzzles exist.
    final picked = selectDailyPuzzles(easyOnly, '2027-01-06');
    expect(picked.every((p) => p.difficulty == 1), isTrue);
  });

  test('ignores draft and practice puzzles', () {
    final picked = selectDailyPuzzles(bank, '2027-05-05');
    expect(
      picked.every((p) => p.status == PuzzleStatus.approved && p.pool == PuzzlePool.daily),
      isTrue,
    );
  });
}
