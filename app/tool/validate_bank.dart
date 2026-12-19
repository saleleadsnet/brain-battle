// Puzzle bank validator (GDD §3). Exits non-zero on any issue.
//
// Run from app/:  dart run tool/validate_bank.dart [path/to/bank.json]
import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/puzzle_validator.dart';

void main(List<String> args) {
  final path = args.isEmpty ? 'assets/puzzles/bank_v1.json' : args.first;
  final PuzzleBank bank;
  try {
    bank = PuzzleBank.fromJson(
      Map<String, Object?>.from(jsonDecode(File(path).readAsStringSync()) as Map),
    );
  } on Object catch (e) {
    stderr.writeln('FAIL $path could not be parsed: $e');
    exitCode = 1;
    return;
  }
  final issues = const PuzzleValidator().validateBank(bank);
  if (issues.isNotEmpty) {
    stderr.writeln('FAIL ${issues.length} issue(s) in $path:');
    for (final i in issues) {
      stderr.writeln('  - $i');
    }
    exitCode = 1;
    return;
  }
  stdout.writeln('OK $path: bank ${bank.bankVersion}, ${bank.puzzles.length} puzzles');
  for (final c in PuzzleCategory.values) {
    final daily = bank.playable(c, PuzzlePool.daily);
    final byDifficulty = [1, 2, 3].map((d) => daily.where((p) => p.difficulty == d).length);
    stdout.writeln(
      '  ${c.id.padRight(13)} daily ${daily.length} (difficulty 1/2/3: ${byDifficulty.join('/')})',
    );
  }
}
