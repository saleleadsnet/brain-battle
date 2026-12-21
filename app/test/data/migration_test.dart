import 'package:brain_battle/data/achievement_repository.dart';
import 'package:brain_battle/data/db/app_database.dart';
import 'package:brain_battle/data/play_repository.dart';
import 'package:brain_battle/data/progress_repository.dart';
import 'package:brain_battle/domain/achievements.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import '../generated_migrations/schema.dart';
import '../generated_migrations/schema_v1.dart' as v1;
import '../generated_migrations/schema_v2.dart' as v2;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  for (final from in [1, 2]) {
    test('v$from → v3 matches the exported v3 schema', () async {
      final schema = await verifier.schemaAt(from);
      final db = AppDatabase(schema.newConnection());
      await verifier.migrateAndValidate(db, 3);
      await db.close();
    });
  }

  test('upgrading from v2 keeps an unfinished Practice session', () async {
    final schema = await verifier.schemaAt(2);
    final old = v2.DatabaseAtV2(schema.newConnection());
    await old.customStatement(
      'INSERT INTO play_sessions (kind, bank_version, scoring_version, puzzle_ids, '
      'current_index, current_elapsed_ms, status, started_at) '
      "VALUES ('practice', 'practice-1.0', 1, '[\"a\",\"b\"]', 1, 2500, 'in_progress', 1798800000)",
    );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);
    final play = (await PlayRepository(db).unfinished(PlayKind.practice))!;
    expect((play.currentIndex, play.currentElapsedMs, play.currentHintUsed), (1, 2500, false));
    await db.close();
  });

  test('upgrading from Phase 1 keeps every Daily result', () async {
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());
    final started = DateTime.utc(2027, 1, 1, 9).millisecondsSinceEpoch ~/ 1000;
    for (final (i, day) in ['2027-01-01', '2027-01-02', '2027-01-03'].indexed) {
      await old.customStatement(
        'INSERT INTO daily_sessions (date_key, bank_version, scoring_version, puzzle_ids, '
        'current_index, current_elapsed_ms, status, mode, total_score, started_at, completed_at) '
        "VALUES (?, '2026.12.0', 1, '[\"a\",\"b\",\"c\",\"d\",\"e\"]', 5, 0, 'completed', "
        "'offline', ?, ?, ?)",
        [day, 500 + 100 * i, started + 86400 * i, started + 86400 * i + 120],
      );
      for (var pos = 0; pos < 5; pos++) {
        await old.customStatement(
          'INSERT INTO puzzle_results (date_key, position, puzzle_id, category, c_num, c_den, '
          'time_ms, timed_out, base_score, speed_score, answer_json, answered_at) '
          "VALUES (?, ?, ?, 'logic', 1, 1, 5000, 0, 100, ?, NULL, ?)",
          [day, pos, 'log-00000$pos', (i * 10 + pos), started + 86400 * i + pos],
        );
      }
    }
    // An unfinished Daily (resumable) too.
    await old.customStatement(
      'INSERT INTO daily_sessions (date_key, bank_version, scoring_version, puzzle_ids, '
      'current_index, current_elapsed_ms, status, mode, total_score, started_at, completed_at) '
      "VALUES ('2027-01-04', '2026.12.0', 1, '[\"a\",\"b\",\"c\",\"d\",\"e\"]', 2, 4321, "
      "'in_progress', 'offline', NULL, ?, NULL)",
      [started + 86400 * 3],
    );
    await old.close();

    final db = AppDatabase(schema.newConnection());
    await verifier.migrateAndValidate(db, 3);

    final progress = ProgressRepository(db);
    expect(await progress.completedScores(), {
      '2027-01-01': 500,
      '2027-01-02': 600,
      '2027-01-03': 700,
    });
    final s2 = (await progress.session('2027-01-02'))!;
    expect(s2.isCompleted, isTrue);
    expect(s2.outcomes, hasLength(5));
    expect(s2.outcomes.first.puzzleId, 'log-000000');
    final unfinished = (await progress.session('2027-01-04'))!;
    expect(unfinished.isCompleted, isFalse);
    expect((unfinished.currentIndex, unfinished.currentElapsedMs), (2, 4321));

    // New tables start empty and work.
    final plays = PlayRepository(db);
    expect(await plays.practiceStats().then((s) => s.puzzlesAnswered), 0);
    final achievements = AchievementRepository(db);
    final fresh = await achievements.unlockEarned(nowUtc: DateTime.utc(2027, 1, 4, 12));
    expect(fresh, containsAll([Achievement.firstDaily, Achievement.perfect5, Achievement.streak3]));
    await db.close();
  });
}
