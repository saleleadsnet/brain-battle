import 'package:brain_battle/core/date_keys.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('UTC boundaries', () {
    expect(dateKeyFor(DateTime.utc(2027, 1, 1, 23, 59, 59, 999)), '2027-01-01');
    expect(dateKeyFor(DateTime.utc(2027, 1, 2)), '2027-01-02');
  });

  test('the key depends only on the UTC instant, not the device time zone', () {
    // 09:30 UTC is 23:30 the day before in UTC−10 and 23:30 the same day in
    // UTC+14: both players are on the 2027-06-15 set.
    final instant = DateTime.utc(2027, 6, 15, 9, 30);
    final local = DateTime.fromMillisecondsSinceEpoch(instant.millisecondsSinceEpoch);
    expect(local.isUtc, isFalse);
    expect(dateKeyFor(local), '2027-06-15');
    expect(dateKeyFor(instant), '2027-06-15');
  });

  test('DST switch dates do not change day keys or day indexes', () {
    for (final key in ['2027-03-14', '2027-03-28', '2027-04-04', '2027-10-31', '2027-11-07']) {
      final d = parseDateKey(key);
      expect(dateKeyFor(d), key);
      expect(dayIndexFor(nextDateKey(key)) - dayIndexFor(key), 1);
    }
  });

  test('day index is relative to 2027-01-01 and negative before it', () {
    expect(dayIndexFor('2027-01-01'), 0);
    expect(dayIndexFor('2027-01-31'), 30);
    expect(dayIndexFor('2026-12-31'), -1);
    expect(dayIndexFor('2028-01-01'), 365);
    expect(dayIndexFor('2028-03-01'), 425); // 2028 is a leap year
  });

  test('parseDateKey rejects malformed and impossible dates', () {
    expect(() => parseDateKey('2027-1-1'), throwsFormatException);
    expect(() => parseDateKey('2027-02-30'), throwsFormatException);
    expect(() => parseDateKey('2027-13-01'), throwsFormatException);
  });

  test('nextUtcMidnight', () {
    expect(nextUtcMidnight(DateTime.utc(2027, 12, 31, 18)), DateTime.utc(2028, 1, 1));
    expect(nextUtcMidnight(DateTime.utc(2027, 3, 1)), DateTime.utc(2027, 3, 2));
  });
}
