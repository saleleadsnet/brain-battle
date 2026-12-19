import 'dart:convert';
import 'dart:isolate';

import 'package:flutter/services.dart';

import '../../domain/models/puzzle.dart';
import '../../domain/puzzle_validator.dart';

const bundledBankAsset = 'assets/puzzles/bank_v1.json';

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

  /// Pure function so it can run in an isolate and in tests.
  static PuzzleBank parseAndValidate(String raw) {
    final bank = PuzzleBank.fromJson(Map<String, Object?>.from(jsonDecode(raw) as Map));
    final issues = const PuzzleValidator().validateBank(bank);
    if (issues.isNotEmpty) throw InvalidBankException(issues);
    return bank;
  }
}
