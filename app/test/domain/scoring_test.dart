import 'package:brain_battle/domain/scoring.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  test('GDD §5 worked example scores 178', () {
    final s = scorePuzzle(cNum: 1, cDen: 1, timeMs: 17500, limitMs: 45000, parMs: 10000);
    expect(s.base, 100);
    expect(s.speed, 78);
    expect(s.total, 178);
  });

  test('matches every shared scoring vector', () {
    final cases = (vectors('scoring_v1.json')['cases'] as List).cast<Map<String, Object?>>();
    expect(cases, isNotEmpty);
    for (final c in cases) {
      final s = scorePuzzle(
        cNum: c['cNum'] as int,
        cDen: c['cDen'] as int,
        timeMs: c['timeMs'] as int,
        limitMs: c['limitMs'] as int,
        parMs: c['parMs'] as int,
        timedOut: c['timedOut'] as bool,
      );
      expect((s.base, s.speed), (c['base'], c['speed']), reason: '$c');
    }
  });

  test('at or under par gives full speed; at or over limit gives none', () {
    expect(scorePuzzle(cNum: 1, cDen: 1, timeMs: 6000, limitMs: 30000, parMs: 6000).total, 200);
    expect(scorePuzzle(cNum: 1, cDen: 1, timeMs: 0, limitMs: 30000, parMs: 6000).total, 200);
    expect(scorePuzzle(cNum: 1, cDen: 1, timeMs: 30000, limitMs: 30000, parMs: 6000).total, 100);
    expect(scorePuzzle(cNum: 1, cDen: 1, timeMs: 99999, limitMs: 30000, parMs: 6000).total, 100);
  });

  test('wrong or timed-out answers score zero', () {
    expect(scorePuzzle(cNum: 0, cDen: 1, timeMs: 1, limitMs: 30000, parMs: 6000).total, 0);
    expect(
      scorePuzzle(cNum: 1, cDen: 1, timeMs: 1, limitMs: 30000, parMs: 6000, timedOut: true).total,
      0,
    );
  });

  test('partial credit scales base and speed with integer flooring', () {
    // c = 2/3, t = par → base floor(66.6)=66, speed floor(66.6)=66
    final s = scorePuzzle(cNum: 2, cDen: 3, timeMs: 8000, limitMs: 30000, parMs: 8000);
    expect((s.base, s.speed), (66, 66));
  });

  test('a perfect Daily 5 is exactly 1000', () {
    expect(maxDailyScore, 1000);
    expect(5 * scorePuzzle(cNum: 1, cDen: 1, timeMs: 0, limitMs: 800, parMs: 250).total, 1000);
  });

  test('rejects invalid inputs', () {
    expect(
      () => scorePuzzle(cNum: 1, cDen: 0, timeMs: 0, limitMs: 2, parMs: 1),
      throwsArgumentError,
    );
    expect(
      () => scorePuzzle(cNum: 2, cDen: 1, timeMs: 0, limitMs: 2, parMs: 1),
      throwsArgumentError,
    );
    expect(
      () => scorePuzzle(cNum: 1, cDen: 1, timeMs: 0, limitMs: 2, parMs: 2),
      throwsArgumentError,
    );
  });

  test('integerMedian', () {
    expect(integerMedian([]), isNull);
    expect(integerMedian([300]), 300);
    expect(integerMedian([400, 200, 300]), 300);
    expect(integerMedian([200, 301, 400, 100]), 250); // floor((200+301)/2)
  });
}
