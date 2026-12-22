import '../../domain/grading.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/scoring.dart';

/// The server's view of one verified play (firebase/functions/src/attempts.ts).
class OnlineAttempt {
  const OnlineAttempt({
    required this.id,
    required this.dateKey,
    required this.isFinal,
    required this.closed,
    required this.puzzleIds,
    required this.bankVersion,
    required this.scoringVersion,
    required this.opened,
    required this.outcomes,
    required this.score,
  });

  factory OnlineAttempt.fromJson(Map<String, Object?> j) => OnlineAttempt(
    id: j['attemptId']! as String,
    dateKey: j['dateKey']! as String,
    isFinal: j['status'] == 'final',
    closed: j['closed'] == true,
    puzzleIds: List<String>.from(j['puzzleIds']! as List),
    bankVersion: j['bankVersion']! as String,
    scoringVersion: _int(j['scoringVersion']),
    opened: _int(j['opened']),
    outcomes: [
      for (final o in j['outcomes']! as List) outcomeFromJson(Map<String, Object?>.from(o as Map)),
    ],
    score: j['score'] == null ? null : _int(j['score']),
  );

  final String id;
  final String dateKey;
  final bool isFinal;

  /// Out of time before all puzzles were answered.
  final bool closed;
  final List<String> puzzleIds;
  final String bankVersion;
  final int scoringVersion;

  /// Puzzles whose server clock has started.
  final int opened;
  final List<PuzzleOutcome> outcomes;
  final int? score;
}

/// The server's grade of one answer.
PuzzleOutcome outcomeFromJson(Map<String, Object?> j) => PuzzleOutcome(
  puzzleId: j['puzzleId']! as String,
  category:
      PuzzleCategory.tryParse(j['category'] as String?) ??
      (throw FormatException('Unknown category', j['category'])),
  cNum: _int(j['cNum']),
  cDen: _int(j['cDen']),
  timeMs: _int(j['timeMs']),
  timedOut: j['timedOut'] == true,
  score: PuzzleScore(base: _int(j['base']), speed: _int(j['speed'])),
);

/// What to do next with a verified challenge.
enum FriendNext { own, done, daily, friend, unfinishedDaily, expired }

/// A verified friend challenge as its holder may see it.
class FriendChallenge {
  const FriendChallenge({
    required this.code,
    required this.dateKey,
    required this.creatorName,
    required this.creatorAvatarId,
    required this.creatorScore,
    required this.expiresAt,
    required this.next,
    this.myScore,
    this.completions,
  });

  factory FriendChallenge.fromJson(Map<String, Object?> j) => FriendChallenge(
    code: j['code']! as String,
    dateKey: j['dateKey']! as String,
    creatorName: j['creatorName']! as String,
    creatorAvatarId: j['creatorAvatarId']! as String,
    creatorScore: _int(j['creatorScore']),
    expiresAt: DateTime.fromMillisecondsSinceEpoch(_int(j['expiresAt']), isUtc: true),
    next: switch (j['next']) {
      'own' => FriendNext.own,
      'done' => FriendNext.done,
      'daily' => FriendNext.daily,
      'friend' => FriendNext.friend,
      'unfinished-daily' => FriendNext.unfinishedDaily,
      _ => FriendNext.expired,
    },
    myScore: j['myScore'] == null ? null : _int(j['myScore']),
    completions: j['completions'] == null ? null : _int(j['completions']),
  );

  final String code;
  final String dateKey;
  final String creatorName;
  final String creatorAvatarId;
  final int creatorScore;
  final DateTime expiresAt;
  final FriendNext next;
  final int? myScore;

  /// Friends who finished it; only told to the creator.
  final int? completions;
}

/// The player's own place on a board; [entry] fields are null without one.
class MyRank {
  const MyRank({required this.board, this.rank, this.score, this.totalTimeMs});

  factory MyRank.fromJson(Map<String, Object?> j) {
    final e = j['entry'] as Map?;
    return MyRank(
      board: j['board']! as String,
      rank: e == null ? null : _int(e['rank']),
      score: e == null ? null : _int(e['score']),
      totalTimeMs: e == null ? null : _int(e['totalTimeMs']),
    );
  }

  final String board;
  final int? rank;
  final int? score;
  final int? totalTimeMs;
}

/// Codes of verified challenges: 8 Crockford characters, the first G–Z. An
/// offline code always starts with a character below G (its version is 1 or
/// 2), so the two kinds can never be mistaken for each other.
final _serverCode = RegExp(r'^[G-HJKMNP-TV-Z][0-9A-HJKMNP-TV-Z]{7}$');

/// Finds a verified challenge code in what the player typed or pasted.
String? parseVerifiedCode(String input) {
  const shape = r'BB[-\s_]?([0-9A-Za-z]{4})[-\s_]?([0-9A-Za-z]{4})';
  var inMessage = RegExp('$shape(?![0-9A-Za-z])', caseSensitive: false).firstMatch(input);
  // A text field drops the line break after the code of a pasted message, so
  // the code can run into the next word (see parseChallengeInput).
  if (inMessage == null && input.trim().contains(RegExp(r'\s'))) {
    inMessage = RegExp(shape, caseSensitive: false).firstMatch(input);
  }
  var s = inMessage == null ? input : '${inMessage.group(1)}${inMessage.group(2)}';
  s = s
      .toUpperCase()
      .replaceAll(RegExp(r'[\s\-_]'), '')
      .replaceAll(RegExp('[IL]'), '1')
      .replaceAll('O', '0');
  return _serverCode.hasMatch(s) ? s : null;
}

String displayVerifiedCode(String code) => 'BB-${code.substring(0, 4)}-${code.substring(4)}';

int _int(Object? v) => (v! as num).toInt();
