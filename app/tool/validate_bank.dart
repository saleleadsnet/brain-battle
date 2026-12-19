// Puzzle bank validator (GDD §3). Exits non-zero on any issue.
//
// Run from app/:  dart run tool/validate_bank.dart
// Validates the Daily bank, the Practice bank (Phase 2) and that the two
// share no ids or content.
import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';

const dailyPath = 'assets/puzzles/bank_v1.json';
const practicePath = 'assets/puzzles/practice_v1.json';

void main(List<String> args) {
  final daily = _load(dailyPath);
  final practice = _load(practicePath);
  if (daily == null || practice == null) {
    exitCode = 1;
    return;
  }
  const v = PuzzleValidator();
  final issues = [
    ...v.validateBank(daily),
    ...v.validateBank(practice, requiredPool: PuzzlePool.practice),
    ...v.validateCrossBank(daily, practice),
  ];
  if (issues.isNotEmpty) {
    stderr.writeln('FAIL ${issues.length} issue(s):');
    for (final i in issues) {
      stderr.writeln('  - $i');
    }
    exitCode = 1;
    return;
  }
  for (final (path, bank, pool) in [
    (dailyPath, daily, PuzzlePool.daily),
    (practicePath, practice, PuzzlePool.practice),
  ]) {
    stdout.writeln(
      'OK $path: bank ${bank.bankVersion} (major ${bank.majorVersion}), '
      '${bank.puzzles.length} puzzles',
    );
    for (final c in PuzzleCategory.values) {
      final list = bank.playable(c, pool);
      final byDifficulty = [1, 2, 3].map((d) => list.where((p) => p.difficulty == d).length);
      stdout.writeln(
        '  ${c.id.padRight(13)} ${pool.id} ${list.length} '
        '(difficulty 1/2/3: ${byDifficulty.join('/')})',
      );
    }
  }
  stdout.writeln('OK no shared ids or content between the daily and practice banks');
}

PuzzleBank? _load(String path) {
  try {
    return PuzzleBank.fromJson(
      Map<String, Object?>.from(jsonDecode(File(path).readAsStringSync()) as Map),
    );
  } on Object catch (e) {
    stderr.writeln('FAIL $path could not be parsed: $e');
    return null;
  }
}
