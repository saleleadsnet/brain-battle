import '../core/hashing.dart';
import 'challenge_code.dart';
import 'daily_selection.dart' show dailyCategoryOrder;
import 'models/puzzle.dart';
import 'models/puzzle_category.dart';

/// Why a challenge code cannot be played with the installed puzzles.
enum ChallengeAvailability {
  ok,

  /// The code was made with a newer practice bank: the app needs an update.
  needsUpdate,
}

ChallengeAvailability challengeAvailability(ChallengeCode code, PuzzleBank practiceBank) =>
    code.bankMajor > practiceBank.majorVersion
    ? ChallengeAvailability.needsUpdate
    : ChallengeAvailability.ok;

/// The five puzzles of a friend challenge (GDD §8.1), one per category in the
/// Daily order, drawn **only from the Practice pool** of the code's bank
/// major version. Every device with that major version gets the same five.
///
/// Algorithm (pinned by `shared-test-vectors/challenge_codes_v1.json` and
/// `challenge_codes_v2.json`):
/// `rng = Mulberry32(fnv1a32("bb-ch-v<format version>|<major>|<seed>"))`; for each category
/// the approved practice puzzles with `sinceMajor <= major`, sorted by id,
/// give `pool[rng.nextInt(pool.length)]`.
List<Puzzle> selectChallengePuzzles(PuzzleBank practiceBank, ChallengeCode code) {
  if (challengeAvailability(code, practiceBank) != ChallengeAvailability.ok) {
    throw StateError('Challenge needs practice bank major ${code.bankMajor}');
  }
  final rng = Mulberry32(fnv1a32('bb-ch-v${code.version}|${code.bankMajor}|${code.seed}'));
  return [
    for (final category in dailyCategoryOrder)
      () {
        final pool = challengePool(practiceBank, category, code.bankMajor);
        if (pool.isEmpty) throw StateError('No practice puzzles for ${category.id}');
        return pool[rng.nextInt(pool.length)];
      }(),
  ];
}

/// Practice puzzles of [category] usable by codes of bank [major], by id.
List<Puzzle> challengePool(PuzzleBank practiceBank, PuzzleCategory category, int major) => [
  for (final p in practiceBank.playable(category, PuzzlePool.practice))
    if (p.sinceMajor <= major) p,
]..sort((a, b) => a.id.compareTo(b.id));
