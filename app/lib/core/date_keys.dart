/// UTC day keys. All daily logic is keyed by the UTC calendar date so that
/// daylight-saving changes and local time zones never move a day boundary.
library;

/// The first day of the Daily 5 calendar (day index 0), see GDD §4.
final DateTime dailyEpochUtc = DateTime.utc(2027, 1, 1);

/// `YYYY-MM-DD` for the UTC calendar date of [instant].
String dateKeyFor(DateTime instant) {
  final utc = instant.toUtc();
  final y = utc.year.toString().padLeft(4, '0');
  final m = utc.month.toString().padLeft(2, '0');
  final d = utc.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parses a `YYYY-MM-DD` key into a UTC midnight [DateTime].
DateTime parseDateKey(String key) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(key);
  if (match == null) throw FormatException('Invalid date key', key);
  final date = DateTime.utc(
    int.parse(match.group(1)!),
    int.parse(match.group(2)!),
    int.parse(match.group(3)!),
  );
  if (dateKeyFor(date) != key) throw FormatException('Invalid date', key);
  return date;
}

/// Whole days between [dailyEpochUtc] and [key]; negative before the epoch.
int dayIndexFor(String key) => parseDateKey(key).difference(dailyEpochUtc).inDays;

/// The key of the day after [key].
String nextDateKey(String key) => dateKeyFor(parseDateKey(key).add(const Duration(days: 1)));

/// The next UTC midnight strictly after [instant].
DateTime nextUtcMidnight(DateTime instant) {
  final utc = instant.toUtc();
  return DateTime.utc(utc.year, utc.month, utc.day + 1);
}

/// ISO 8601 week of a day key, e.g. `2026-W53` for 2027-01-01. Weeks start
/// on Monday; the week belongs to the year that holds its Thursday.
String isoWeekKey(String key) {
  final day = parseDateKey(key);
  final thursday = day.add(Duration(days: 4 - day.weekday));
  final week = thursday.difference(DateTime.utc(thursday.year)).inDays ~/ 7 + 1;
  return '${thursday.year}-W${week.toString().padLeft(2, '0')}';
}
