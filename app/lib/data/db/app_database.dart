import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// One Daily 5 attempt per UTC day (offline, `mode = local` in Phase 1).
@DataClassName('DailySessionRow')
class DailySessions extends Table {
  /// UTC day key, `YYYY-MM-DD`.
  TextColumn get dateKey => text()();

  /// Bank version the five puzzles were selected from.
  TextColumn get bankVersion => text()();
  IntColumn get scoringVersion => integer()();

  /// JSON array of the five puzzle IDs, in play order.
  TextColumn get puzzleIds => text()();

  /// Index of the next puzzle to play (0–5).
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();

  /// Answer time already spent on the current puzzle, saved so that closing
  /// the app does not reset the timer.
  IntColumn get currentElapsedMs => integer().withDefault(const Constant(0))();

  /// `in_progress` or `completed`.
  TextColumn get status => text()();

  /// `local` (offline, never ranked) or `verified` (scored by the server).
  TextColumn get mode => text().withDefault(const Constant('local'))();
  IntColumn get totalScore => integer().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

  /// Verified mode (schema v4): the server's attempt and the key that makes
  /// submitting it repeatable without counting twice.
  TextColumn get attemptId => text().nullable()();
  TextColumn get idempotencyKey => text().nullable()();

  /// When the server confirmed the final score. Null on a finished verified
  /// session means the confirmation still has to be fetched.
  DateTimeColumn get verifiedAt => dateTime().nullable()();

  /// When this day reached the player's account. Null = not yet.
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {dateKey};
}

/// A finished day restored from the player's account that was not played on
/// this phone (schema v4). Only the totals are known.
@DataClassName('CloudDayRow')
class CloudDays extends Table {
  TextColumn get dateKey => text()();
  IntColumn get score => integer()();
  IntColumn get correct => integer()();
  BoolColumn get verified => boolean()();
  DateTimeColumn get completedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {dateKey};
}

/// The outcome of each puzzle in a session.
@DataClassName('PuzzleResultRow')
class PuzzleResults extends Table {
  TextColumn get dateKey =>
      text().references(DailySessions, #dateKey, onDelete: KeyAction.cascade)();

  /// Position in the Daily 5 (0–4).
  IntColumn get position => integer()();
  TextColumn get puzzleId => text()();
  TextColumn get category => text()();
  IntColumn get cNum => integer()();
  IntColumn get cDen => integer()();
  IntColumn get timeMs => integer()();
  BoolColumn get timedOut => boolean()();
  IntColumn get baseScore => integer()();
  IntColumn get speedScore => integer()();

  /// The player's answer as JSON (see `PlayerAnswer.toJson`); null if timed out.
  TextColumn get answerJson => text().nullable()();
  DateTimeColumn get answeredAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {dateKey, position};
}

/// A Practice session or a friend challenge play (schema v2, Phase 2).
/// Never affects Daily streaks or Brain Score.
@DataClassName('PlaySessionRow')
class PlaySessions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// `practice` or `challenge`.
  TextColumn get kind => text()();

  /// Practice category id, or null for Mixed practice and challenges.
  TextColumn get category => text().nullable()();

  /// Canonical challenge code (8 characters) for challenge plays.
  TextColumn get challengeCode => text().nullable()();
  TextColumn get bankVersion => text()();
  IntColumn get scoringVersion => integer()();

  /// JSON array of puzzle IDs, in play order.
  TextColumn get puzzleIds => text()();
  IntColumn get currentIndex => integer().withDefault(const Constant(0))();
  IntColumn get currentElapsedMs => integer().withDefault(const Constant(0))();

  /// A hint was taken on the current puzzle, saved so that leaving and
  /// resuming does not give the speed bonus back (schema v3).
  BoolColumn get currentHintUsed => boolean().withDefault(const Constant(false))();

  /// `in_progress`, `completed` or `abandoned`.
  TextColumn get status => text()();
  IntColumn get totalScore => integer().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();
}

/// One answered puzzle of a [PlaySessions] row.
@DataClassName('PlayResultRow')
class PlayResults extends Table {
  IntColumn get sessionId => integer().references(PlaySessions, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get puzzleId => text()();
  TextColumn get category => text()();
  IntColumn get cNum => integer()();
  IntColumn get cDen => integer()();
  IntColumn get timeMs => integer()();
  BoolColumn get timedOut => boolean()();
  IntColumn get baseScore => integer()();
  IntColumn get speedScore => integer()();

  /// A hint was used: the speed bonus is 0 (GDD §5).
  BoolColumn get hintUsed => boolean().withDefault(const Constant(false))();

  /// The stored result is from the one allowed retry (speed bonus 0).
  BoolColumn get retried => boolean().withDefault(const Constant(false))();

  /// Fully correct on the first attempt (accuracy counts this).
  BoolColumn get firstTryCorrect => boolean()();
  TextColumn get answerJson => text().nullable()();

  /// UTC day of the answer, for the 100 XP/day practice cap.
  TextColumn get dayKey => text()();
  DateTimeColumn get answeredAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {sessionId, position};
}

/// Friend challenges created or received on this device (GDD §8.1).
@DataClassName('ChallengeRow')
class Challenges extends Table {
  /// Canonical 8-character code.
  TextColumn get code => text()();

  /// `created` (by this player) or `received`.
  TextColumn get role => text()();
  IntColumn get bankMajor => integer()();
  IntColumn get seed => integer()();

  /// The other player's claimed score from the share text (received
  /// challenges only). Always shown as unverified.
  IntColumn get claimedScore => integer().nullable()();
  IntColumn get sessionId => integer().nullable().references(PlaySessions, #id)();
  DateTimeColumn get createdAt => dateTime()();

  /// When the creator first shared or copied the code.
  DateTimeColumn get sharedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {code};
}

/// Verified friend challenges seen on this phone (schema v4, GDD §8.2). The
/// server holds the truth; this is the last known state for the list.
@DataClassName('VerifiedChallengeRow')
class VerifiedChallenges extends Table {
  /// 8 characters, first one G–Z (never a valid offline code).
  TextColumn get code => text()();

  /// `created` or `received`.
  TextColumn get role => text()();
  TextColumn get dateKey => text()();
  TextColumn get creatorName => text()();
  IntColumn get creatorScore => integer()();
  IntColumn get myScore => integer().nullable()();
  DateTimeColumn get expiresAt => dateTime()();
  DateTimeColumn get addedAt => dateTime()();

  /// When the creator first shared the code.
  DateTimeColumn get sharedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {code};
}

/// Unlocked achievements (GDD §7). One row per achievement, written once.
@DataClassName('AchievementRow')
class Achievements extends Table {
  /// Stable id from `Achievement.id`.
  TextColumn get id => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  /// Set when synced to the server (Phase 3). Null = local only.
  DateTimeColumn get syncedAt => dateTime().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    DailySessions,
    PuzzleResults,
    CloudDays,
    PlaySessions,
    PlayResults,
    Challenges,
    VerifiedChallenges,
    Achievements,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The on-device database file `brain_battle.sqlite`.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'brain_battle'));

  /// v1: Phase 1 (Daily). v2: Phase 2 adds Practice/challenge plays,
  /// challenges and achievements. v3: the hint flag of the current puzzle in
  /// play_sessions. v4: Phase 3 adds the server attempt and sync state of a
  /// Daily, days restored from the account and verified challenges. Schemas are exported to app/drift_schemas/
  /// and every upgrade is tested from each older version.
  @override
  int get schemaVersion => 4;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Only additive steps: existing Daily progress is never touched.
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        // Created from the current definitions, so v3's column is included.
        await m.createTable(playSessions);
        await m.createTable(playResults);
        await m.createTable(challenges);
        await m.createTable(achievements);
      } else if (from < 3) {
        await m.addColumn(playSessions, playSessions.currentHintUsed);
      }
      if (from < 4) {
        await m.addColumn(dailySessions, dailySessions.attemptId);
        await m.addColumn(dailySessions, dailySessions.idempotencyKey);
        await m.addColumn(dailySessions, dailySessions.verifiedAt);
        await m.addColumn(dailySessions, dailySessions.syncedAt);
        await m.createTable(cloudDays);
        await m.createTable(verifiedChallenges);
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
