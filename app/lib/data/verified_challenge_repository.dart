import 'package:drift/drift.dart';

import '../services/backend/online_models.dart';
import 'db/app_database.dart';

/// The verified friend challenges this phone has seen (GDD §8.2). Kept apart
/// from the offline ones, whose scores are only claims.
class VerifiedChallengeRepository {
  VerifiedChallengeRepository(this._db);

  final AppDatabase _db;

  Future<List<VerifiedChallengeRow>> history() =>
      (_db.select(_db.verifiedChallenges)..orderBy([(c) => OrderingTerm.desc(c.addedAt)])).get();

  /// Saves the server's latest state; keeps when it was added and shared.
  Future<void> save(FriendChallenge c, {required DateTime nowUtc}) async {
    final row = VerifiedChallengesCompanion.insert(
      code: c.code,
      role: c.next == FriendNext.own ? 'created' : 'received',
      dateKey: c.dateKey,
      creatorName: c.creatorName,
      creatorScore: c.creatorScore,
      myScore: Value(c.myScore),
      expiresAt: c.expiresAt,
      addedAt: nowUtc,
    );
    await _db
        .into(_db.verifiedChallenges)
        .insert(row, onConflict: DoUpdate((_) => row.copyWith(addedAt: const Value.absent())));
  }

  Future<void> markShared(String code, DateTime nowUtc) =>
      (_db.update(_db.verifiedChallenges)..where((c) => c.code.equals(code) & c.sharedAt.isNull()))
          .write(VerifiedChallengesCompanion(sharedAt: Value(nowUtc)));
}
