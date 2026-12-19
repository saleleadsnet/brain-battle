import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/puzzle_validator.dart';

const bundledBankAsset = 'assets/puzzles/bank_v1.json';

/// The separate Practice pool (Phase 2). Friend challenges draw from it too.
const bundledPracticeAsset = 'assets/puzzles/practice_v1.json';

/// Thrown when the bundled bank fails validation. CI runs the same validator,
/// so this should only ever be seen during development.
class InvalidBankException implements Exception {
  InvalidBankException(this.issues);
  final List<ValidationIssue> issues;

  @override
  String toString() => 'InvalidBankException: ${issues.length} issue(s), first: ${issues.first}';
}

/// Loads the bundled puzzle bank, parsing and validating off the UI isolate.
class PuzzleBankLoader {
  const PuzzleBankLoader(this._bundle);

  final AssetBundle _bundle;

  Future<PuzzleBank> load() async {
    final raw = await _bundle.loadString(bundledBankAsset, cache: false);
    return Isolate.run(() => parseAndValidate(raw));
  }

  /// Loads the Practice bank and checks it shares nothing with [daily].
  Future<PuzzleBank> loadPractice(PuzzleBank daily) async {
    final raw = await _bundle.loadString(bundledPracticeAsset, cache: false);
    return Isolate.run(() => parseAndValidatePractice(raw, daily));
  }

  /// Pure function so it can run in an isolate and in tests.
  static PuzzleBank parseAndValidate(String raw) {
    final bank = PuzzleBank.fromJson(Map<String, Object?>.from(jsonDecode(raw) as Map));
    final issues = const PuzzleValidator().validateBank(bank);
    if (issues.isNotEmpty) throw InvalidBankException(issues);
    return bank;
  }

  static PuzzleBank parseAndValidatePractice(String raw, PuzzleBank daily) {
    final bank = PuzzleBank.fromJson(Map<String, Object?>.from(jsonDecode(raw) as Map));
    const v = PuzzleValidator();
    final issues = [
      ...v.validateBank(bank, requiredPool: PuzzlePool.practice),
      ...v.validateCrossBank(daily, bank),
    ];
    if (issues.isNotEmpty) throw InvalidBankException(issues);
    return bank;
  }
}
