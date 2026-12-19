import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/domain/progression.dart';
import 'package:flutter_test/flutter_test.dart';

List<String> days(String from, int count, {Set<int> skip = const {}}) {
  final out = <String>[];
  var d = from;
  for (var i = 0; i < count; i++) {
    if (!skip.contains(i)) out.add(d);
    d = nextDateKey(d);
  }
  return out;
}

void main() {
  group('streak', () {
    test('empty history', () {
      final s = computeStreak([], '2027-01-10');
      expect((s.current, s.freezes), (0, 0));
    });

    test('consecutive days count; unplayed today does not break it', () {
      expect(computeStreak(days('2027-01-01', 3), '2027-01-03').current, 3);
      expect(computeStreak(days('2027-01-01', 3), '2027-01-04').current, 3);
    });

    test('a missed day without a freeze resets the streak', () {
      // played 01, 02, missed 03, played 04
      expect(computeStreak(days('2027-01-01', 4, skip: {2}), '2027-01-04').current, 1);
      // played 01–03, missed 04, today is 05 and not yet played
      expect(computeStreak(days('2027-01-01', 3), '2027-01-05').current, 0);
    });

    test('a freeze is earned per 7 days, max 2, and auto-applied', () {
      final s7 = computeStreak(days('2027-01-01', 7), '2027-01-07');
      expect((s7.current, s7.freezes), (7, 1));
      final s21 = computeStreak(days('2027-01-01', 21), '2027-01-21');
      expect((s21.current, s21.freezes), (21, 2));
      // 7 days, miss day 8, play day 9: freeze keeps the streak going.
      final kept = computeStreak(days('2027-01-01', 9, skip: {7}), '2027-01-09');
      expect((kept.current, kept.freezes), (8, 0));
    });

    test('completions after today (clock moved back) are ignored', () {
      final s = computeStreak(['2027-01-01', '2027-01-02', '2027-02-01'], '2027-01-02');
      expect(s.current, 2);
    });

    test('duplicate keys count once', () {
      expect(computeStreak(['2027-01-01', '2027-01-01'], '2027-01-01').current, 1);
    });
  });

  group('Brain Score', () {
    test('none until a daily is completed; provisional under 3', () {
      expect(computeBrainScore({}).value, isNull);
      final b = computeBrainScore({'2027-01-01': 600, '2027-01-02': 701});
      expect((b.value, b.provisional), (650, true));
    });

    test('mean of the last 7 completed dailies, floored', () {
      final scores = {
        for (final (i, k) in days('2027-01-01', 9).indexed) k: i == 0 ? 0 : (i == 1 ? 10 : 700),
      };
      final b = computeBrainScore(scores);
      expect((b.value, b.provisional), (700, false));
    });

    test('ignores days after today (clock moved back)', () {
      final b = computeBrainScore({
        '2027-01-01': 600,
        '2027-01-02': 700,
        '2027-01-09': 100,
      }, upTo: '2027-01-02');
      expect((b.value, b.provisional), (650, true));
    });
  });

  test('clock-behind guard', () {
    expect(isClockBehind('2027-01-01', null), isFalse);
    expect(isClockBehind('2027-01-05', '2027-01-05'), isFalse);
    expect(isClockBehind('2027-01-04', '2027-01-05'), isTrue);
  });
}
