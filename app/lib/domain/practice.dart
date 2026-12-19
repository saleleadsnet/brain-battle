import 'dart:math';

import 'models/puzzle.dart';
import 'models/puzzle_category.dart';

/// Puzzles per practice session.
const int practiceSessionLength = 5;

/// XP per practice puzzle answered, and the daily cap (GDD §7).
const int practiceXpPerPuzzle = 5;
const int practiceXpDailyCap = 100;

/// Picks a practice session from the **Practice pool only** (never Daily).
///
/// With [category], [count] puzzles of that category; otherwise "Mixed":
/// one per category in random order. Least-played puzzles come first
/// ([playCounts] by puzzle id), ties broken randomly, so players see new
/// puzzles before repeats.
List<Puzzle> selectPracticePuzzles(
  PuzzleBank practiceBank, {
  PuzzleCategory? category,
  required Map<String, int> playCounts,
  required Random random,
  int count = practiceSessionLength,
}) {
  List<Puzzle> leastPlayed(PuzzleCategory c, int n) {
    final pool = practiceBank.playable(c, PuzzlePool.practice)..shuffle(random);
    // Stable sort keeps the random order among equal play counts.
    final indexed = pool.indexed.toList()
      ..sort((a, b) {
        final byCount = (playCounts[a.$2.id] ?? 0).compareTo(playCounts[b.$2.id] ?? 0);
        return byCount != 0 ? byCount : a.$1.compareTo(b.$1);
      });
    return [for (final e in indexed.take(n)) e.$2];
  }

  if (category != null) return leastPlayed(category, count);
  return [for (final c in PuzzleCategory.values) ...leastPlayed(c, 1)]..shuffle(random);
}

/// Practice XP earned on one UTC day for [answered] practice puzzles.
int practiceXpForDay(int answered) => min(answered * practiceXpPerPuzzle, practiceXpDailyCap);
