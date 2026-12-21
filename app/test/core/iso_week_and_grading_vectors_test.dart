import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

/// The same files check the Cloud Functions, so app and server can't drift.
void main() {
  test('ISO weeks match the shared vectors', () {
    final cases = vectors('days_v1.json')['cases']! as List;
    expect(cases, isNotEmpty);
    for (final c in cases.cast<Map<String, Object?>>()) {
      expect(isoWeekKey(c['dateKey']! as String), c['isoWeek'], reason: '${c['dateKey']}');
    }
  });

  test('grading and scoring match the shared vectors', () {
    final bank = loadBundledBank();
    final cases = vectors('grading_v1.json')['cases']! as List;
    expect(cases.length, greaterThan(50));
    for (final c in cases.cast<Map<String, Object?>>()) {
      final o = evaluatePuzzle(
        puzzle: bank.byId(c['puzzleId']! as String)!,
        answer: PlayerAnswer.fromJson(Map<String, Object?>.from(c['answer']! as Map)),
        answerTimeMs: c['answerTimeMs']! as int,
      );
      expect(
        {
          'cNum': o.cNum,
          'cDen': o.cDen,
          'timeMs': o.timeMs,
          'base': o.score.base,
          'speed': o.score.speed,
        },
        c['expected'],
        reason: '$c',
      );
    }
  });
}
