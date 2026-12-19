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

  /// `local` (offline). Phase 3 adds `verified`.
  TextColumn get mode => text().withDefault(const Constant('local'))();
  IntColumn get totalScore => integer().nullable()();
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get completedAt => dateTime().nullable()();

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

@DriftDatabase(tables: [DailySessions, PuzzleResults])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// The on-device database file `brain_battle.sqlite`.
  factory AppDatabase.open() => AppDatabase(driftDatabase(name: 'brain_battle'));

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Future versions add steps here; schemas are exported to
    // app/drift_schemas/ so migrations can be tested.
    onUpgrade: (m, from, to) async {},
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}
