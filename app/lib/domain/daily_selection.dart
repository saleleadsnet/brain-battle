import '../core/date_keys.dart';
import '../core/hashing.dart';
import 'models/puzzle.dart';
import 'models/puzzle_category.dart';

/// The fixed order of categories in every Daily 5.
const List<PuzzleCategory> dailyCategoryOrder = [
  PuzzleCategory.memory,
  PuzzleCategory.numberLogic,
  PuzzleCategory.oddOneOut,
  PuzzleCategory.logic,
  PuzzleCategory.reaction,
];

/// Allowed difficulties by UTC weekday (GDD §2 "Difficulty").
Set<int> difficultyBandFor(String dateKey) {
  final weekday = parseDateKey(dateKey).weekday; // 1 = Monday (UTC date)
  return switch (weekday) {
    DateTime.monday || DateTime.tuesday => const {1, 2},
    DateTime.wednesday || DateTime.thursday => const {2},
    _ => const {2, 3},
  };
}

/// Shuffle seed for a category's daily pool: FNV-1a-32 of
/// `"bb-v1|<bankVersion>|<category>"`.
int poolSeed(String bankVersion, PuzzleCategory category) =>
    fnv1a32('bb-v1|$bankVersion|${category.id}');

/// The weekday group of a UTC date: 0 = Mon/Tue, 1 = Wed/Thu, 2 = Fri–Sun.
int weekdayGroupFor(String dateKey) => _groupOfWeekday(parseDateKey(dateKey).weekday);

int _groupOfWeekday(int weekday) => switch (weekday) {
  DateTime.monday || DateTime.tuesday => 0,
  DateTime.wednesday || DateTime.thursday => 1,
  _ => 2,
};

/// The preferred difficulty for a weekday group (inside the GDD band, and
/// one difficulty per group so the groups never share puzzles).
const List<int> _groupDifficulty = [1, 2, 3];

/// Number of days in [weekdayGroupFor]'s group before day [day] (counted
/// from the epoch; negative before it). Consecutive days of the same group
/// get consecutive ordinals, so a group's list is walked without repeats.
int groupOrdinal(int day) {
  final week = (day - day % 7) ~/ 7; // floor division (Dart % is non-negative)
  final r = day % 7;
  final group = _groupOfWeekday(_weekdayOfDayIndex(day));
  var ordinal = week * _groupSizes[group];
  for (var j = 0; j < r; j++) {
    if (_groupOfWeekday(_weekdayOfDayIndex(j)) == group) ordinal++;
  }
  return ordinal;
}

/// ISO weekday (1 = Monday) of a day index; day 0 (2027-01-01) is a Friday.
int _weekdayOfDayIndex(int day) => (day + 4) % 7 + 1;

/// Days per week in each group.
const List<int> _groupSizes = [2, 2, 3];

/// Selects the offline Daily 5 for [dateKey] (GDD §4, as amended by D-28).
///
/// For each category the approved daily pool is put in canonical order (by
/// id) and shuffled with [poolSeed]. Each weekday group (Mon/Tue, Wed/Thu,
/// Fri–Sun) walks its own list: the puzzles of the group's difficulty
/// (1, 2, 3), falling back to the GDD band, then to the whole pool, if that
/// is empty. The puzzle is `list[groupOrdinal mod list.length]`, so a puzzle
/// never repeats until its group's list is used up, the same puzzle never
/// appears on two different weekday groups, and every player on the same
/// bank version gets the same five puzzles.
List<Puzzle> selectDailyPuzzles(PuzzleBank bank, String dateKey) {
  final day = dayIndexFor(dateKey);
  final group = weekdayGroupFor(dateKey);
  final band = difficultyBandFor(dateKey);
  final ordinal = groupOrdinal(day);
  return [
    for (final category in dailyCategoryOrder)
      _pick(bank, category, ordinal, _groupDifficulty[group], band),
  ];
}

Puzzle _pick(PuzzleBank bank, PuzzleCategory category, int ordinal, int difficulty, Set<int> band) {
  final pool = bank.playable(category, PuzzlePool.daily)..sort((a, b) => a.id.compareTo(b.id));
  if (pool.isEmpty) {
    throw StateError('No approved daily puzzles for ${category.id}');
  }
  final shuffled = deterministicShuffle(pool, poolSeed(bank.bankVersion, category));
  final exact = shuffled.where((p) => p.difficulty == difficulty).toList();
  final inBand = shuffled.where((p) => band.contains(p.difficulty)).toList();
  final candidates = exact.isNotEmpty ? exact : (inBand.isNotEmpty ? inBand : shuffled);
  final index = ((ordinal % candidates.length) + candidates.length) % candidates.length;
  return candidates[index];
}
