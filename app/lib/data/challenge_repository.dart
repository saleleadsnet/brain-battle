import 'package:drift/drift.dart';

import '../domain/challenge_code.dart';
import 'db/app_database.dart';
import 'play_repository.dart';

enum ChallengeRole { created, received }

/// A challenge on this device with the player's own result, if played.
class StoredChallenge {
  const StoredChallenge({
    required this.code,
    required this.role,
    required this.claimedScore,
    required this.createdAt,
    required this.sharedAt,
    required this.play,
  });

  final ChallengeCode code;
  final ChallengeRole role;

  /// The other player's score from their message: unverified.
  final int? claimedScore;
  final DateTime createdAt;
  final DateTime? sharedAt;

  /// The player's own play of this challenge (null if not started).
  final StoredPlay? play;

  int? get myScore => play != null && play!.isCompleted ? play!.score : null;

  /// The message this player sends: an invitation, or a reply to the creator.
  String shareText(int score) => role == ChallengeRole.created
      ? challengeShareText(code, score)
      : challengeReplyText(code, score);

  /// Whether [shared] is the message this player sent, pasted back in.
  bool isOwnMessage(SharedChallenge shared) =>
      shared.claimedScore != null &&
      shared.claimedScore == myScore &&
      shared.isReply == (role == ChallengeRole.received);
}

/// Local history of offline friend challenges (GDD §8.1).
class ChallengeRepository {
  ChallengeRepository(this._db, this._plays);

  final AppDatabase _db;
  final PlayRepository _plays;

  /// Saves a challenge the first time it is seen; later calls keep the first
  /// row (its role and claimed score) but fill a missing claimed score.
  Future<void> save({
    required ChallengeCode code,
    required ChallengeRole role,
    int? claimedScore,
    required DateTime nowUtc,
  }) async {
    await _db
        .into(_db.challenges)
        .insert(
          ChallengesCompanion.insert(
            code: code.canonical,
            role: role.name,
            bankMajor: code.bankMajor,
            seed: code.seed,
            claimedScore: Value(claimedScore),
            createdAt: nowUtc,
          ),
          mode: InsertMode.insertOrIgnore,
        );
    if (claimedScore != null) {
      await (_db.update(_db.challenges)
            ..where((c) => c.code.equals(code.canonical) & c.claimedScore.isNull()))
          .write(ChallengesCompanion(claimedScore: Value(claimedScore)));
    }
  }

  /// Replaces the friend's claimed score (the player chose the new one).
  Future<void> replaceClaimedScore(ChallengeCode code, int score) async {
    await (_db.update(_db.challenges)..where((c) => c.code.equals(code.canonical))).write(
      ChallengesCompanion(claimedScore: Value(score)),
    );
  }

  Future<void> attachPlay(ChallengeCode code, int playId) async {
    await (_db.update(_db.challenges)..where((c) => c.code.equals(code.canonical))).write(
      ChallengesCompanion(sessionId: Value(playId)),
    );
  }

  /// Records that the creator shared or copied the code (Challenger).
  Future<void> markShared(ChallengeCode code, DateTime nowUtc) async {
    await (_db.update(_db.challenges)
          ..where((c) => c.code.equals(code.canonical) & c.sharedAt.isNull()))
        .write(ChallengesCompanion(sharedAt: Value(nowUtc)));
  }

  Future<StoredChallenge?> challenge(ChallengeCode code) async {
    final row = await (_db.select(
      _db.challenges,
    )..where((c) => c.code.equals(code.canonical))).getSingleOrNull();
    return row == null ? null : _toStored(row);
  }

  /// All challenges, newest first.
  Future<List<StoredChallenge>> history() async {
    final rows = await (_db.select(
      _db.challenges,
    )..orderBy([(c) => OrderingTerm.desc(c.createdAt)])).get();
    return [for (final r in rows) await _toStored(r)];
  }

  Future<StoredChallenge> _toStored(ChallengeRow row) async => StoredChallenge(
    // The stored canonical code carries its format version (1 or 2).
    code: ChallengeCode.parse(row.code),
    role: row.role == 'received' ? ChallengeRole.received : ChallengeRole.created,
    claimedScore: row.claimedScore,
    createdAt: row.createdAt,
    sharedAt: row.sharedAt,
    play: row.sessionId == null ? null : await _plays.play(row.sessionId!),
  );
}
