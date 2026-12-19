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

  group('Phase 2 streak details', () {
    test('best streak survives a reset', () {
      // 5 days, miss 2 (no freeze yet), then 2 days.
      final s = computeStreak(days('2027-01-01', 9, skip: {5, 6}), '2027-01-09');
      expect((s.current, s.best), (2, 5));
    });

    test('days to next freeze counts down and restarts after a miss', () {
      expect(computeStreak(days('2027-01-01', 1), '2027-01-01').daysToNextFreeze, 6);
      expect(computeStreak(days('2027-01-01', 6), '2027-01-06').daysToNextFreeze, 1);
      expect(computeStreak(days('2027-01-01', 7), '2027-01-07').daysToNextFreeze, 7);
      final afterMiss = computeStreak(days('2027-01-01', 10, skip: {7}), '2027-01-10');
      expect(afterMiss.daysToNextFreeze, 5);
    });

    test('records which missed days a freeze covered; never more than 2 held', () {
      // 14 days (2 freezes), miss 15 and 16, play 17.
      final s = computeStreak(days('2027-01-01', 17, skip: {14, 15}), '2027-01-17');
      expect(s.freezesUsedOn, ['2027-01-15', '2027-01-16']);
      expect((s.current, s.freezes), (15, 0));
      final long = computeStreak(days('2027-01-01', 70), '2027-03-11');
      expect(long.freezes, maxFreezes);
    });

    test('a third missed day in a row breaks the streak even with 2 freezes', () {
      final s = computeStreak(days('2027-01-01', 18, skip: {14, 15, 16}), '2027-01-18');
      expect(s.current, 1);
      expect(s.best, 14);
    });
  });

  group('XP and levels', () {
    test('level n needs 50·n·(n+1) XP; new players start at level 0', () {
      expect([for (var n = 0; n <= 4; n++) xpForLevel(n)], [0, 100, 300, 600, 1000]);
      expect(levelForXp(0), 0);
      expect(levelForXp(99), 0);
      expect(levelForXp(100), 1);
      expect(levelForXp(299), 1);
      expect(levelForXp(300), 2);
      expect(levelForXp(1000), 4);
    });

    test('Daily XP is the score divided by 10, rounded down', () {
      expect(dailyXpForScore(0), 0);
      expect(dailyXpForScore(178), 17);
      expect(dailyXpForScore(1000), 100);
    });

    test('summary keeps Daily and Practice XP apart', () {
      const x = XpSummary(dailyXp: 250, practiceXp: 100);
      expect(x.total, 350);
      expect(x.level, 2);
      expect(x.levelStartXp, 300);
      expect(x.nextLevelXp, 600);
      expect(x.levelProgress, closeTo(50 / 300, 1e-9));
    });
  });
}
