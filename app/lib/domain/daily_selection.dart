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

/// Selects the offline Daily 5 for [dateKey] (GDD §4).
///
/// For each category the approved daily pool is put in canonical order (by
/// id), shuffled with [poolSeed], then filtered to the weekday's difficulty
/// band (whole pool if the band is empty). The puzzle is
/// `filtered[dayIndex mod filtered.length]`, so every player on the same
/// bank version gets the same five puzzles.
List<Puzzle> selectDailyPuzzles(PuzzleBank bank, String dateKey) {
  final day = dayIndexFor(dateKey);
  final band = difficultyBandFor(dateKey);
  return [for (final category in dailyCategoryOrder) _pick(bank, category, day, band)];
}

Puzzle _pick(PuzzleBank bank, PuzzleCategory category, int day, Set<int> band) {
  final pool = bank.playable(category, PuzzlePool.daily)..sort((a, b) => a.id.compareTo(b.id));
  if (pool.isEmpty) {
    throw StateError('No approved daily puzzles for ${category.id}');
  }
  final shuffled = deterministicShuffle(pool, poolSeed(bank.bankVersion, category));
  final inBand = shuffled.where((p) => band.contains(p.difficulty)).toList();
  final candidates = inBand.isEmpty ? shuffled : inBand;
  final index = ((day % candidates.length) + candidates.length) % candidates.length;
  return candidates[index];
}
