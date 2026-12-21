import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/data/bank/puzzle_bank_loader.dart';
import 'package:brain_battle/domain/models/puzzle.dart';

/// Reads a JSON file relative to the app package (tests run from app/).
Object? readJson(String path) => jsonDecode(File(path).readAsStringSync());

/// The real bundled bank, parsed and validated exactly like the app does.
PuzzleBank loadBundledBank() =>
    PuzzleBankLoader.parseAndValidate(File('assets/puzzles/bank_v1.json').readAsStringSync());

/// The real bundled Practice bank, validated against the Daily bank.
PuzzleBank loadBundledPracticeBank([PuzzleBank? daily]) =>
    PuzzleBankLoader.parseAndValidatePractice(
      File('assets/puzzles/practice_v1.json').readAsStringSync(),
      daily ?? loadBundledBank(),
    );

Map<String, Object?> vectors(String name) =>
    readJson('../shared-test-vectors/$name') as Map<String, Object?>;

/// A minimal valid puzzle JSON for validator fixtures.
Map<String, Object?> mcqJson({
  String id = 'num-000001',
  String category = 'number_logic',
  Map<String, Object?> content = const {'type': 'sequence'},
  List<String> options = const ['1', '2', '3', '4'],
  List<String> accepted = const ['2'],
  int difficulty = 1,
  int timeLimitMs = 45000,
  int parMs = 10000,
  String explanation = 'Because.',
  String prompt = '1, 2, ?',
  String status = 'approved',
}) => {
  'id': id,
  'category': category,
  'pool': 'daily',
  'difficulty': difficulty,
  'locale': 'en',
  'status': status,
  'prompt': prompt,
  'content': content,
  'answerFormat': 'mcq',
  'options': options,
  'accepted': accepted,
  'explanation': explanation,
  'timeLimitMs': timeLimitMs,
  'parMs': parMs,
  'rev': 1,
};
