// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $DailySessionsTable extends DailySessions
    with TableInfo<$DailySessionsTable, DailySessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DailySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankVersionMeta = const VerificationMeta('bankVersion');
  @override
  late final GeneratedColumn<String> bankVersion = GeneratedColumn<String>(
    'bank_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoringVersionMeta = const VerificationMeta('scoringVersion');
  @override
  late final GeneratedColumn<int> scoringVersion = GeneratedColumn<int>(
    'scoring_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puzzleIdsMeta = const VerificationMeta('puzzleIds');
  @override
  late final GeneratedColumn<String> puzzleIds = GeneratedColumn<String>(
    'puzzle_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta('currentIndex');
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentElapsedMsMeta = const VerificationMeta('currentElapsedMs');
  @override
  late final GeneratedColumn<int> currentElapsedMs = GeneratedColumn<int>(
    'current_elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _modeMeta = const VerificationMeta('mode');
  @override
  late final GeneratedColumn<String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('local'),
  );
  static const VerificationMeta _totalScoreMeta = const VerificationMeta('totalScore');
  @override
  late final GeneratedColumn<int> totalScore = GeneratedColumn<int>(
    'total_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _attemptIdMeta = const VerificationMeta('attemptId');
  @override
  late final GeneratedColumn<String> attemptId = GeneratedColumn<String>(
    'attempt_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _idempotencyKeyMeta = const VerificationMeta('idempotencyKey');
  @override
  late final GeneratedColumn<String> idempotencyKey = GeneratedColumn<String>(
    'idempotency_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _verifiedAtMeta = const VerificationMeta('verifiedAt');
  @override
  late final GeneratedColumn<DateTime> verifiedAt = GeneratedColumn<DateTime>(
    'verified_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    dateKey,
    bankVersion,
    scoringVersion,
    puzzleIds,
    currentIndex,
    currentElapsedMs,
    status,
    mode,
    totalScore,
    startedAt,
    completedAt,
    attemptId,
    idempotencyKey,
    verifiedAt,
    syncedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'daily_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<DailySessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta, dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('bank_version')) {
      context.handle(
        _bankVersionMeta,
        bankVersion.isAcceptableOrUnknown(data['bank_version']!, _bankVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_bankVersionMeta);
    }
    if (data.containsKey('scoring_version')) {
      context.handle(
        _scoringVersionMeta,
        scoringVersion.isAcceptableOrUnknown(data['scoring_version']!, _scoringVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_scoringVersionMeta);
    }
    if (data.containsKey('puzzle_ids')) {
      context.handle(
        _puzzleIdsMeta,
        puzzleIds.isAcceptableOrUnknown(data['puzzle_ids']!, _puzzleIdsMeta),
      );
    } else if (isInserting) {
      context.missing(_puzzleIdsMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(data['current_index']!, _currentIndexMeta),
      );
    }
    if (data.containsKey('current_elapsed_ms')) {
      context.handle(
        _currentElapsedMsMeta,
        currentElapsedMs.isAcceptableOrUnknown(data['current_elapsed_ms']!, _currentElapsedMsMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('mode')) {
      context.handle(_modeMeta, mode.isAcceptableOrUnknown(data['mode']!, _modeMeta));
    }
    if (data.containsKey('total_score')) {
      context.handle(
        _totalScoreMeta,
        totalScore.isAcceptableOrUnknown(data['total_score']!, _totalScoreMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(data['completed_at']!, _completedAtMeta),
      );
    }
    if (data.containsKey('attempt_id')) {
      context.handle(
        _attemptIdMeta,
        attemptId.isAcceptableOrUnknown(data['attempt_id']!, _attemptIdMeta),
      );
    }
    if (data.containsKey('idempotency_key')) {
      context.handle(
        _idempotencyKeyMeta,
        idempotencyKey.isAcceptableOrUnknown(data['idempotency_key']!, _idempotencyKeyMeta),
      );
    }
    if (data.containsKey('verified_at')) {
      context.handle(
        _verifiedAtMeta,
        verifiedAt.isAcceptableOrUnknown(data['verified_at']!, _verifiedAtMeta),
      );
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey};
  @override
  DailySessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DailySessionRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      bankVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_version'],
      )!,
      scoringVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scoring_version'],
      )!,
      puzzleIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}puzzle_ids'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      currentElapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_elapsed_ms'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      mode: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      totalScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_score'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
      attemptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_id'],
      ),
      idempotencyKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}idempotency_key'],
      ),
      verifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}verified_at'],
      ),
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $DailySessionsTable createAlias(String alias) {
    return $DailySessionsTable(attachedDatabase, alias);
  }
}

class DailySessionRow extends DataClass implements Insertable<DailySessionRow> {
  /// UTC day key, `YYYY-MM-DD`.
  final String dateKey;

  /// Bank version the five puzzles were selected from.
  final String bankVersion;
  final int scoringVersion;

  /// JSON array of the five puzzle IDs, in play order.
  final String puzzleIds;

  /// Index of the next puzzle to play (0–5).
  final int currentIndex;

  /// Answer time already spent on the current puzzle, saved so that closing
  /// the app does not reset the timer.
  final int currentElapsedMs;

  /// `in_progress` or `completed`.
  final String status;

  /// `local` (offline, never ranked) or `verified` (scored by the server).
  final String mode;
  final int? totalScore;
  final DateTime startedAt;
  final DateTime? completedAt;

  /// Verified mode (schema v4): the server's attempt and the key that makes
  /// submitting it repeatable without counting twice.
  final String? attemptId;
  final String? idempotencyKey;

  /// When the server confirmed the final score. Null on a finished verified
  /// session means the confirmation still has to be fetched.
  final DateTime? verifiedAt;

  /// When this day reached the player's account. Null = not yet.
  final DateTime? syncedAt;
  const DailySessionRow({
    required this.dateKey,
    required this.bankVersion,
    required this.scoringVersion,
    required this.puzzleIds,
    required this.currentIndex,
    required this.currentElapsedMs,
    required this.status,
    required this.mode,
    this.totalScore,
    required this.startedAt,
    this.completedAt,
    this.attemptId,
    this.idempotencyKey,
    this.verifiedAt,
    this.syncedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['bank_version'] = Variable<String>(bankVersion);
    map['scoring_version'] = Variable<int>(scoringVersion);
    map['puzzle_ids'] = Variable<String>(puzzleIds);
    map['current_index'] = Variable<int>(currentIndex);
    map['current_elapsed_ms'] = Variable<int>(currentElapsedMs);
    map['status'] = Variable<String>(status);
    map['mode'] = Variable<String>(mode);
    if (!nullToAbsent || totalScore != null) {
      map['total_score'] = Variable<int>(totalScore);
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    if (!nullToAbsent || attemptId != null) {
      map['attempt_id'] = Variable<String>(attemptId);
    }
    if (!nullToAbsent || idempotencyKey != null) {
      map['idempotency_key'] = Variable<String>(idempotencyKey);
    }
    if (!nullToAbsent || verifiedAt != null) {
      map['verified_at'] = Variable<DateTime>(verifiedAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  DailySessionsCompanion toCompanion(bool nullToAbsent) {
    return DailySessionsCompanion(
      dateKey: Value(dateKey),
      bankVersion: Value(bankVersion),
      scoringVersion: Value(scoringVersion),
      puzzleIds: Value(puzzleIds),
      currentIndex: Value(currentIndex),
      currentElapsedMs: Value(currentElapsedMs),
      status: Value(status),
      mode: Value(mode),
      totalScore: totalScore == null && nullToAbsent ? const Value.absent() : Value(totalScore),
      startedAt: Value(startedAt),
      completedAt: completedAt == null && nullToAbsent ? const Value.absent() : Value(completedAt),
      attemptId: attemptId == null && nullToAbsent ? const Value.absent() : Value(attemptId),
      idempotencyKey: idempotencyKey == null && nullToAbsent
          ? const Value.absent()
          : Value(idempotencyKey),
      verifiedAt: verifiedAt == null && nullToAbsent ? const Value.absent() : Value(verifiedAt),
      syncedAt: syncedAt == null && nullToAbsent ? const Value.absent() : Value(syncedAt),
    );
  }

  factory DailySessionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return DailySessionRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      bankVersion: serializer.fromJson<String>(json['bankVersion']),
      scoringVersion: serializer.fromJson<int>(json['scoringVersion']),
      puzzleIds: serializer.fromJson<String>(json['puzzleIds']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      currentElapsedMs: serializer.fromJson<int>(json['currentElapsedMs']),
      status: serializer.fromJson<String>(json['status']),
      mode: serializer.fromJson<String>(json['mode']),
      totalScore: serializer.fromJson<int?>(json['totalScore']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
      attemptId: serializer.fromJson<String?>(json['attemptId']),
      idempotencyKey: serializer.fromJson<String?>(json['idempotencyKey']),
      verifiedAt: serializer.fromJson<DateTime?>(json['verifiedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'bankVersion': serializer.toJson<String>(bankVersion),
      'scoringVersion': serializer.toJson<int>(scoringVersion),
      'puzzleIds': serializer.toJson<String>(puzzleIds),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'currentElapsedMs': serializer.toJson<int>(currentElapsedMs),
      'status': serializer.toJson<String>(status),
      'mode': serializer.toJson<String>(mode),
      'totalScore': serializer.toJson<int?>(totalScore),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
      'attemptId': serializer.toJson<String?>(attemptId),
      'idempotencyKey': serializer.toJson<String?>(idempotencyKey),
      'verifiedAt': serializer.toJson<DateTime?>(verifiedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  DailySessionRow copyWith({
    String? dateKey,
    String? bankVersion,
    int? scoringVersion,
    String? puzzleIds,
    int? currentIndex,
    int? currentElapsedMs,
    String? status,
    String? mode,
    Value<int?> totalScore = const Value.absent(),
    DateTime? startedAt,
    Value<DateTime?> completedAt = const Value.absent(),
    Value<String?> attemptId = const Value.absent(),
    Value<String?> idempotencyKey = const Value.absent(),
    Value<DateTime?> verifiedAt = const Value.absent(),
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => DailySessionRow(
    dateKey: dateKey ?? this.dateKey,
    bankVersion: bankVersion ?? this.bankVersion,
    scoringVersion: scoringVersion ?? this.scoringVersion,
    puzzleIds: puzzleIds ?? this.puzzleIds,
    currentIndex: currentIndex ?? this.currentIndex,
    currentElapsedMs: currentElapsedMs ?? this.currentElapsedMs,
    status: status ?? this.status,
    mode: mode ?? this.mode,
    totalScore: totalScore.present ? totalScore.value : this.totalScore,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    attemptId: attemptId.present ? attemptId.value : this.attemptId,
    idempotencyKey: idempotencyKey.present ? idempotencyKey.value : this.idempotencyKey,
    verifiedAt: verifiedAt.present ? verifiedAt.value : this.verifiedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  DailySessionRow copyWithCompanion(DailySessionsCompanion data) {
    return DailySessionRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      bankVersion: data.bankVersion.present ? data.bankVersion.value : this.bankVersion,
      scoringVersion: data.scoringVersion.present ? data.scoringVersion.value : this.scoringVersion,
      puzzleIds: data.puzzleIds.present ? data.puzzleIds.value : this.puzzleIds,
      currentIndex: data.currentIndex.present ? data.currentIndex.value : this.currentIndex,
      currentElapsedMs: data.currentElapsedMs.present
          ? data.currentElapsedMs.value
          : this.currentElapsedMs,
      status: data.status.present ? data.status.value : this.status,
      mode: data.mode.present ? data.mode.value : this.mode,
      totalScore: data.totalScore.present ? data.totalScore.value : this.totalScore,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      completedAt: data.completedAt.present ? data.completedAt.value : this.completedAt,
      attemptId: data.attemptId.present ? data.attemptId.value : this.attemptId,
      idempotencyKey: data.idempotencyKey.present ? data.idempotencyKey.value : this.idempotencyKey,
      verifiedAt: data.verifiedAt.present ? data.verifiedAt.value : this.verifiedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('DailySessionRow(')
          ..write('dateKey: $dateKey, ')
          ..write('bankVersion: $bankVersion, ')
          ..write('scoringVersion: $scoringVersion, ')
          ..write('puzzleIds: $puzzleIds, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('currentElapsedMs: $currentElapsedMs, ')
          ..write('status: $status, ')
          ..write('mode: $mode, ')
          ..write('totalScore: $totalScore, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('attemptId: $attemptId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    dateKey,
    bankVersion,
    scoringVersion,
    puzzleIds,
    currentIndex,
    currentElapsedMs,
    status,
    mode,
    totalScore,
    startedAt,
    completedAt,
    attemptId,
    idempotencyKey,
    verifiedAt,
    syncedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is DailySessionRow &&
          other.dateKey == this.dateKey &&
          other.bankVersion == this.bankVersion &&
          other.scoringVersion == this.scoringVersion &&
          other.puzzleIds == this.puzzleIds &&
          other.currentIndex == this.currentIndex &&
          other.currentElapsedMs == this.currentElapsedMs &&
          other.status == this.status &&
          other.mode == this.mode &&
          other.totalScore == this.totalScore &&
          other.startedAt == this.startedAt &&
          other.completedAt == this.completedAt &&
          other.attemptId == this.attemptId &&
          other.idempotencyKey == this.idempotencyKey &&
          other.verifiedAt == this.verifiedAt &&
          other.syncedAt == this.syncedAt);
}

class DailySessionsCompanion extends UpdateCompanion<DailySessionRow> {
  final Value<String> dateKey;
  final Value<String> bankVersion;
  final Value<int> scoringVersion;
  final Value<String> puzzleIds;
  final Value<int> currentIndex;
  final Value<int> currentElapsedMs;
  final Value<String> status;
  final Value<String> mode;
  final Value<int?> totalScore;
  final Value<DateTime> startedAt;
  final Value<DateTime?> completedAt;
  final Value<String?> attemptId;
  final Value<String?> idempotencyKey;
  final Value<DateTime?> verifiedAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const DailySessionsCompanion({
    this.dateKey = const Value.absent(),
    this.bankVersion = const Value.absent(),
    this.scoringVersion = const Value.absent(),
    this.puzzleIds = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.currentElapsedMs = const Value.absent(),
    this.status = const Value.absent(),
    this.mode = const Value.absent(),
    this.totalScore = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.attemptId = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  DailySessionsCompanion.insert({
    required String dateKey,
    required String bankVersion,
    required int scoringVersion,
    required String puzzleIds,
    this.currentIndex = const Value.absent(),
    this.currentElapsedMs = const Value.absent(),
    required String status,
    this.mode = const Value.absent(),
    this.totalScore = const Value.absent(),
    required DateTime startedAt,
    this.completedAt = const Value.absent(),
    this.attemptId = const Value.absent(),
    this.idempotencyKey = const Value.absent(),
    this.verifiedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       bankVersion = Value(bankVersion),
       scoringVersion = Value(scoringVersion),
       puzzleIds = Value(puzzleIds),
       status = Value(status),
       startedAt = Value(startedAt);
  static Insertable<DailySessionRow> custom({
    Expression<String>? dateKey,
    Expression<String>? bankVersion,
    Expression<int>? scoringVersion,
    Expression<String>? puzzleIds,
    Expression<int>? currentIndex,
    Expression<int>? currentElapsedMs,
    Expression<String>? status,
    Expression<String>? mode,
    Expression<int>? totalScore,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? completedAt,
    Expression<String>? attemptId,
    Expression<String>? idempotencyKey,
    Expression<DateTime>? verifiedAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (bankVersion != null) 'bank_version': bankVersion,
      if (scoringVersion != null) 'scoring_version': scoringVersion,
      if (puzzleIds != null) 'puzzle_ids': puzzleIds,
      if (currentIndex != null) 'current_index': currentIndex,
      if (currentElapsedMs != null) 'current_elapsed_ms': currentElapsedMs,
      if (status != null) 'status': status,
      if (mode != null) 'mode': mode,
      if (totalScore != null) 'total_score': totalScore,
      if (startedAt != null) 'started_at': startedAt,
      if (completedAt != null) 'completed_at': completedAt,
      if (attemptId != null) 'attempt_id': attemptId,
      if (idempotencyKey != null) 'idempotency_key': idempotencyKey,
      if (verifiedAt != null) 'verified_at': verifiedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  DailySessionsCompanion copyWith({
    Value<String>? dateKey,
    Value<String>? bankVersion,
    Value<int>? scoringVersion,
    Value<String>? puzzleIds,
    Value<int>? currentIndex,
    Value<int>? currentElapsedMs,
    Value<String>? status,
    Value<String>? mode,
    Value<int?>? totalScore,
    Value<DateTime>? startedAt,
    Value<DateTime?>? completedAt,
    Value<String?>? attemptId,
    Value<String?>? idempotencyKey,
    Value<DateTime?>? verifiedAt,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return DailySessionsCompanion(
      dateKey: dateKey ?? this.dateKey,
      bankVersion: bankVersion ?? this.bankVersion,
      scoringVersion: scoringVersion ?? this.scoringVersion,
      puzzleIds: puzzleIds ?? this.puzzleIds,
      currentIndex: currentIndex ?? this.currentIndex,
      currentElapsedMs: currentElapsedMs ?? this.currentElapsedMs,
      status: status ?? this.status,
      mode: mode ?? this.mode,
      totalScore: totalScore ?? this.totalScore,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
      attemptId: attemptId ?? this.attemptId,
      idempotencyKey: idempotencyKey ?? this.idempotencyKey,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (bankVersion.present) {
      map['bank_version'] = Variable<String>(bankVersion.value);
    }
    if (scoringVersion.present) {
      map['scoring_version'] = Variable<int>(scoringVersion.value);
    }
    if (puzzleIds.present) {
      map['puzzle_ids'] = Variable<String>(puzzleIds.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (currentElapsedMs.present) {
      map['current_elapsed_ms'] = Variable<int>(currentElapsedMs.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>(mode.value);
    }
    if (totalScore.present) {
      map['total_score'] = Variable<int>(totalScore.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (attemptId.present) {
      map['attempt_id'] = Variable<String>(attemptId.value);
    }
    if (idempotencyKey.present) {
      map['idempotency_key'] = Variable<String>(idempotencyKey.value);
    }
    if (verifiedAt.present) {
      map['verified_at'] = Variable<DateTime>(verifiedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DailySessionsCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('bankVersion: $bankVersion, ')
          ..write('scoringVersion: $scoringVersion, ')
          ..write('puzzleIds: $puzzleIds, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('currentElapsedMs: $currentElapsedMs, ')
          ..write('status: $status, ')
          ..write('mode: $mode, ')
          ..write('totalScore: $totalScore, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt, ')
          ..write('attemptId: $attemptId, ')
          ..write('idempotencyKey: $idempotencyKey, ')
          ..write('verifiedAt: $verifiedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PuzzleResultsTable extends PuzzleResults
    with TableInfo<$PuzzleResultsTable, PuzzleResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PuzzleResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES daily_sessions (date_key) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puzzleIdMeta = const VerificationMeta('puzzleId');
  @override
  late final GeneratedColumn<String> puzzleId = GeneratedColumn<String>(
    'puzzle_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cNumMeta = const VerificationMeta('cNum');
  @override
  late final GeneratedColumn<int> cNum = GeneratedColumn<int>(
    'c_num',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cDenMeta = const VerificationMeta('cDen');
  @override
  late final GeneratedColumn<int> cDen = GeneratedColumn<int>(
    'c_den',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMsMeta = const VerificationMeta('timeMs');
  @override
  late final GeneratedColumn<int> timeMs = GeneratedColumn<int>(
    'time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timedOutMeta = const VerificationMeta('timedOut');
  @override
  late final GeneratedColumn<bool> timedOut = GeneratedColumn<bool>(
    'timed_out',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("timed_out" IN (0, 1))'),
  );
  static const VerificationMeta _baseScoreMeta = const VerificationMeta('baseScore');
  @override
  late final GeneratedColumn<int> baseScore = GeneratedColumn<int>(
    'base_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedScoreMeta = const VerificationMeta('speedScore');
  @override
  late final GeneratedColumn<int> speedScore = GeneratedColumn<int>(
    'speed_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerJsonMeta = const VerificationMeta('answerJson');
  @override
  late final GeneratedColumn<String> answerJson = GeneratedColumn<String>(
    'answer_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta('answeredAt');
  @override
  late final GeneratedColumn<DateTime> answeredAt = GeneratedColumn<DateTime>(
    'answered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    dateKey,
    position,
    puzzleId,
    category,
    cNum,
    cDen,
    timeMs,
    timedOut,
    baseScore,
    speedScore,
    answerJson,
    answeredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'puzzle_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<PuzzleResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta, dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('puzzle_id')) {
      context.handle(
        _puzzleIdMeta,
        puzzleId.isAcceptableOrUnknown(data['puzzle_id']!, _puzzleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_puzzleIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('c_num')) {
      context.handle(_cNumMeta, cNum.isAcceptableOrUnknown(data['c_num']!, _cNumMeta));
    } else if (isInserting) {
      context.missing(_cNumMeta);
    }
    if (data.containsKey('c_den')) {
      context.handle(_cDenMeta, cDen.isAcceptableOrUnknown(data['c_den']!, _cDenMeta));
    } else if (isInserting) {
      context.missing(_cDenMeta);
    }
    if (data.containsKey('time_ms')) {
      context.handle(_timeMsMeta, timeMs.isAcceptableOrUnknown(data['time_ms']!, _timeMsMeta));
    } else if (isInserting) {
      context.missing(_timeMsMeta);
    }
    if (data.containsKey('timed_out')) {
      context.handle(
        _timedOutMeta,
        timedOut.isAcceptableOrUnknown(data['timed_out']!, _timedOutMeta),
      );
    } else if (isInserting) {
      context.missing(_timedOutMeta);
    }
    if (data.containsKey('base_score')) {
      context.handle(
        _baseScoreMeta,
        baseScore.isAcceptableOrUnknown(data['base_score']!, _baseScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_baseScoreMeta);
    }
    if (data.containsKey('speed_score')) {
      context.handle(
        _speedScoreMeta,
        speedScore.isAcceptableOrUnknown(data['speed_score']!, _speedScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_speedScoreMeta);
    }
    if (data.containsKey('answer_json')) {
      context.handle(
        _answerJsonMeta,
        answerJson.isAcceptableOrUnknown(data['answer_json']!, _answerJsonMeta),
      );
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_answeredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey, position};
  @override
  PuzzleResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PuzzleResultRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      puzzleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}puzzle_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      cNum: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}c_num'])!,
      cDen: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}c_den'])!,
      timeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_ms'],
      )!,
      timedOut: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}timed_out'],
      )!,
      baseScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_score'],
      )!,
      speedScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}speed_score'],
      )!,
      answerJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_json'],
      ),
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}answered_at'],
      )!,
    );
  }

  @override
  $PuzzleResultsTable createAlias(String alias) {
    return $PuzzleResultsTable(attachedDatabase, alias);
  }
}

class PuzzleResultRow extends DataClass implements Insertable<PuzzleResultRow> {
  final String dateKey;

  /// Position in the Daily 5 (0–4).
  final int position;
  final String puzzleId;
  final String category;
  final int cNum;
  final int cDen;
  final int timeMs;
  final bool timedOut;
  final int baseScore;
  final int speedScore;

  /// The player's answer as JSON (see `PlayerAnswer.toJson`); null if timed out.
  final String? answerJson;
  final DateTime answeredAt;
  const PuzzleResultRow({
    required this.dateKey,
    required this.position,
    required this.puzzleId,
    required this.category,
    required this.cNum,
    required this.cDen,
    required this.timeMs,
    required this.timedOut,
    required this.baseScore,
    required this.speedScore,
    this.answerJson,
    required this.answeredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['position'] = Variable<int>(position);
    map['puzzle_id'] = Variable<String>(puzzleId);
    map['category'] = Variable<String>(category);
    map['c_num'] = Variable<int>(cNum);
    map['c_den'] = Variable<int>(cDen);
    map['time_ms'] = Variable<int>(timeMs);
    map['timed_out'] = Variable<bool>(timedOut);
    map['base_score'] = Variable<int>(baseScore);
    map['speed_score'] = Variable<int>(speedScore);
    if (!nullToAbsent || answerJson != null) {
      map['answer_json'] = Variable<String>(answerJson);
    }
    map['answered_at'] = Variable<DateTime>(answeredAt);
    return map;
  }

  PuzzleResultsCompanion toCompanion(bool nullToAbsent) {
    return PuzzleResultsCompanion(
      dateKey: Value(dateKey),
      position: Value(position),
      puzzleId: Value(puzzleId),
      category: Value(category),
      cNum: Value(cNum),
      cDen: Value(cDen),
      timeMs: Value(timeMs),
      timedOut: Value(timedOut),
      baseScore: Value(baseScore),
      speedScore: Value(speedScore),
      answerJson: answerJson == null && nullToAbsent ? const Value.absent() : Value(answerJson),
      answeredAt: Value(answeredAt),
    );
  }

  factory PuzzleResultRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PuzzleResultRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      position: serializer.fromJson<int>(json['position']),
      puzzleId: serializer.fromJson<String>(json['puzzleId']),
      category: serializer.fromJson<String>(json['category']),
      cNum: serializer.fromJson<int>(json['cNum']),
      cDen: serializer.fromJson<int>(json['cDen']),
      timeMs: serializer.fromJson<int>(json['timeMs']),
      timedOut: serializer.fromJson<bool>(json['timedOut']),
      baseScore: serializer.fromJson<int>(json['baseScore']),
      speedScore: serializer.fromJson<int>(json['speedScore']),
      answerJson: serializer.fromJson<String?>(json['answerJson']),
      answeredAt: serializer.fromJson<DateTime>(json['answeredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'position': serializer.toJson<int>(position),
      'puzzleId': serializer.toJson<String>(puzzleId),
      'category': serializer.toJson<String>(category),
      'cNum': serializer.toJson<int>(cNum),
      'cDen': serializer.toJson<int>(cDen),
      'timeMs': serializer.toJson<int>(timeMs),
      'timedOut': serializer.toJson<bool>(timedOut),
      'baseScore': serializer.toJson<int>(baseScore),
      'speedScore': serializer.toJson<int>(speedScore),
      'answerJson': serializer.toJson<String?>(answerJson),
      'answeredAt': serializer.toJson<DateTime>(answeredAt),
    };
  }

  PuzzleResultRow copyWith({
    String? dateKey,
    int? position,
    String? puzzleId,
    String? category,
    int? cNum,
    int? cDen,
    int? timeMs,
    bool? timedOut,
    int? baseScore,
    int? speedScore,
    Value<String?> answerJson = const Value.absent(),
    DateTime? answeredAt,
  }) => PuzzleResultRow(
    dateKey: dateKey ?? this.dateKey,
    position: position ?? this.position,
    puzzleId: puzzleId ?? this.puzzleId,
    category: category ?? this.category,
    cNum: cNum ?? this.cNum,
    cDen: cDen ?? this.cDen,
    timeMs: timeMs ?? this.timeMs,
    timedOut: timedOut ?? this.timedOut,
    baseScore: baseScore ?? this.baseScore,
    speedScore: speedScore ?? this.speedScore,
    answerJson: answerJson.present ? answerJson.value : this.answerJson,
    answeredAt: answeredAt ?? this.answeredAt,
  );
  PuzzleResultRow copyWithCompanion(PuzzleResultsCompanion data) {
    return PuzzleResultRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      position: data.position.present ? data.position.value : this.position,
      puzzleId: data.puzzleId.present ? data.puzzleId.value : this.puzzleId,
      category: data.category.present ? data.category.value : this.category,
      cNum: data.cNum.present ? data.cNum.value : this.cNum,
      cDen: data.cDen.present ? data.cDen.value : this.cDen,
      timeMs: data.timeMs.present ? data.timeMs.value : this.timeMs,
      timedOut: data.timedOut.present ? data.timedOut.value : this.timedOut,
      baseScore: data.baseScore.present ? data.baseScore.value : this.baseScore,
      speedScore: data.speedScore.present ? data.speedScore.value : this.speedScore,
      answerJson: data.answerJson.present ? data.answerJson.value : this.answerJson,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PuzzleResultRow(')
          ..write('dateKey: $dateKey, ')
          ..write('position: $position, ')
          ..write('puzzleId: $puzzleId, ')
          ..write('category: $category, ')
          ..write('cNum: $cNum, ')
          ..write('cDen: $cDen, ')
          ..write('timeMs: $timeMs, ')
          ..write('timedOut: $timedOut, ')
          ..write('baseScore: $baseScore, ')
          ..write('speedScore: $speedScore, ')
          ..write('answerJson: $answerJson, ')
          ..write('answeredAt: $answeredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    dateKey,
    position,
    puzzleId,
    category,
    cNum,
    cDen,
    timeMs,
    timedOut,
    baseScore,
    speedScore,
    answerJson,
    answeredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PuzzleResultRow &&
          other.dateKey == this.dateKey &&
          other.position == this.position &&
          other.puzzleId == this.puzzleId &&
          other.category == this.category &&
          other.cNum == this.cNum &&
          other.cDen == this.cDen &&
          other.timeMs == this.timeMs &&
          other.timedOut == this.timedOut &&
          other.baseScore == this.baseScore &&
          other.speedScore == this.speedScore &&
          other.answerJson == this.answerJson &&
          other.answeredAt == this.answeredAt);
}

class PuzzleResultsCompanion extends UpdateCompanion<PuzzleResultRow> {
  final Value<String> dateKey;
  final Value<int> position;
  final Value<String> puzzleId;
  final Value<String> category;
  final Value<int> cNum;
  final Value<int> cDen;
  final Value<int> timeMs;
  final Value<bool> timedOut;
  final Value<int> baseScore;
  final Value<int> speedScore;
  final Value<String?> answerJson;
  final Value<DateTime> answeredAt;
  final Value<int> rowid;
  const PuzzleResultsCompanion({
    this.dateKey = const Value.absent(),
    this.position = const Value.absent(),
    this.puzzleId = const Value.absent(),
    this.category = const Value.absent(),
    this.cNum = const Value.absent(),
    this.cDen = const Value.absent(),
    this.timeMs = const Value.absent(),
    this.timedOut = const Value.absent(),
    this.baseScore = const Value.absent(),
    this.speedScore = const Value.absent(),
    this.answerJson = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PuzzleResultsCompanion.insert({
    required String dateKey,
    required int position,
    required String puzzleId,
    required String category,
    required int cNum,
    required int cDen,
    required int timeMs,
    required bool timedOut,
    required int baseScore,
    required int speedScore,
    this.answerJson = const Value.absent(),
    required DateTime answeredAt,
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       position = Value(position),
       puzzleId = Value(puzzleId),
       category = Value(category),
       cNum = Value(cNum),
       cDen = Value(cDen),
       timeMs = Value(timeMs),
       timedOut = Value(timedOut),
       baseScore = Value(baseScore),
       speedScore = Value(speedScore),
       answeredAt = Value(answeredAt);
  static Insertable<PuzzleResultRow> custom({
    Expression<String>? dateKey,
    Expression<int>? position,
    Expression<String>? puzzleId,
    Expression<String>? category,
    Expression<int>? cNum,
    Expression<int>? cDen,
    Expression<int>? timeMs,
    Expression<bool>? timedOut,
    Expression<int>? baseScore,
    Expression<int>? speedScore,
    Expression<String>? answerJson,
    Expression<DateTime>? answeredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (position != null) 'position': position,
      if (puzzleId != null) 'puzzle_id': puzzleId,
      if (category != null) 'category': category,
      if (cNum != null) 'c_num': cNum,
      if (cDen != null) 'c_den': cDen,
      if (timeMs != null) 'time_ms': timeMs,
      if (timedOut != null) 'timed_out': timedOut,
      if (baseScore != null) 'base_score': baseScore,
      if (speedScore != null) 'speed_score': speedScore,
      if (answerJson != null) 'answer_json': answerJson,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PuzzleResultsCompanion copyWith({
    Value<String>? dateKey,
    Value<int>? position,
    Value<String>? puzzleId,
    Value<String>? category,
    Value<int>? cNum,
    Value<int>? cDen,
    Value<int>? timeMs,
    Value<bool>? timedOut,
    Value<int>? baseScore,
    Value<int>? speedScore,
    Value<String?>? answerJson,
    Value<DateTime>? answeredAt,
    Value<int>? rowid,
  }) {
    return PuzzleResultsCompanion(
      dateKey: dateKey ?? this.dateKey,
      position: position ?? this.position,
      puzzleId: puzzleId ?? this.puzzleId,
      category: category ?? this.category,
      cNum: cNum ?? this.cNum,
      cDen: cDen ?? this.cDen,
      timeMs: timeMs ?? this.timeMs,
      timedOut: timedOut ?? this.timedOut,
      baseScore: baseScore ?? this.baseScore,
      speedScore: speedScore ?? this.speedScore,
      answerJson: answerJson ?? this.answerJson,
      answeredAt: answeredAt ?? this.answeredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (puzzleId.present) {
      map['puzzle_id'] = Variable<String>(puzzleId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (cNum.present) {
      map['c_num'] = Variable<int>(cNum.value);
    }
    if (cDen.present) {
      map['c_den'] = Variable<int>(cDen.value);
    }
    if (timeMs.present) {
      map['time_ms'] = Variable<int>(timeMs.value);
    }
    if (timedOut.present) {
      map['timed_out'] = Variable<bool>(timedOut.value);
    }
    if (baseScore.present) {
      map['base_score'] = Variable<int>(baseScore.value);
    }
    if (speedScore.present) {
      map['speed_score'] = Variable<int>(speedScore.value);
    }
    if (answerJson.present) {
      map['answer_json'] = Variable<String>(answerJson.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(answeredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PuzzleResultsCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('position: $position, ')
          ..write('puzzleId: $puzzleId, ')
          ..write('category: $category, ')
          ..write('cNum: $cNum, ')
          ..write('cDen: $cDen, ')
          ..write('timeMs: $timeMs, ')
          ..write('timedOut: $timedOut, ')
          ..write('baseScore: $baseScore, ')
          ..write('speedScore: $speedScore, ')
          ..write('answerJson: $answerJson, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CloudDaysTable extends CloudDays with TableInfo<$CloudDaysTable, CloudDayRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CloudDaysTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _dateKeyMeta = const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoreMeta = const VerificationMeta('score');
  @override
  late final GeneratedColumn<int> score = GeneratedColumn<int>(
    'score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _correctMeta = const VerificationMeta('correct');
  @override
  late final GeneratedColumn<int> correct = GeneratedColumn<int>(
    'correct',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _verifiedMeta = const VerificationMeta('verified');
  @override
  late final GeneratedColumn<bool> verified = GeneratedColumn<bool>(
    'verified',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("verified" IN (0, 1))'),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [dateKey, score, correct, verified, completedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'cloud_days';
  @override
  VerificationContext validateIntegrity(
    Insertable<CloudDayRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta, dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('score')) {
      context.handle(_scoreMeta, score.isAcceptableOrUnknown(data['score']!, _scoreMeta));
    } else if (isInserting) {
      context.missing(_scoreMeta);
    }
    if (data.containsKey('correct')) {
      context.handle(_correctMeta, correct.isAcceptableOrUnknown(data['correct']!, _correctMeta));
    } else if (isInserting) {
      context.missing(_correctMeta);
    }
    if (data.containsKey('verified')) {
      context.handle(
        _verifiedMeta,
        verified.isAcceptableOrUnknown(data['verified']!, _verifiedMeta),
      );
    } else if (isInserting) {
      context.missing(_verifiedMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(data['completed_at']!, _completedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {dateKey};
  @override
  CloudDayRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CloudDayRow(
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      score: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}score'])!,
      correct: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}correct'],
      )!,
      verified: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}verified'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      )!,
    );
  }

  @override
  $CloudDaysTable createAlias(String alias) {
    return $CloudDaysTable(attachedDatabase, alias);
  }
}

class CloudDayRow extends DataClass implements Insertable<CloudDayRow> {
  final String dateKey;
  final int score;
  final int correct;
  final bool verified;
  final DateTime completedAt;
  const CloudDayRow({
    required this.dateKey,
    required this.score,
    required this.correct,
    required this.verified,
    required this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['date_key'] = Variable<String>(dateKey);
    map['score'] = Variable<int>(score);
    map['correct'] = Variable<int>(correct);
    map['verified'] = Variable<bool>(verified);
    map['completed_at'] = Variable<DateTime>(completedAt);
    return map;
  }

  CloudDaysCompanion toCompanion(bool nullToAbsent) {
    return CloudDaysCompanion(
      dateKey: Value(dateKey),
      score: Value(score),
      correct: Value(correct),
      verified: Value(verified),
      completedAt: Value(completedAt),
    );
  }

  factory CloudDayRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CloudDayRow(
      dateKey: serializer.fromJson<String>(json['dateKey']),
      score: serializer.fromJson<int>(json['score']),
      correct: serializer.fromJson<int>(json['correct']),
      verified: serializer.fromJson<bool>(json['verified']),
      completedAt: serializer.fromJson<DateTime>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'dateKey': serializer.toJson<String>(dateKey),
      'score': serializer.toJson<int>(score),
      'correct': serializer.toJson<int>(correct),
      'verified': serializer.toJson<bool>(verified),
      'completedAt': serializer.toJson<DateTime>(completedAt),
    };
  }

  CloudDayRow copyWith({
    String? dateKey,
    int? score,
    int? correct,
    bool? verified,
    DateTime? completedAt,
  }) => CloudDayRow(
    dateKey: dateKey ?? this.dateKey,
    score: score ?? this.score,
    correct: correct ?? this.correct,
    verified: verified ?? this.verified,
    completedAt: completedAt ?? this.completedAt,
  );
  CloudDayRow copyWithCompanion(CloudDaysCompanion data) {
    return CloudDayRow(
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      score: data.score.present ? data.score.value : this.score,
      correct: data.correct.present ? data.correct.value : this.correct,
      verified: data.verified.present ? data.verified.value : this.verified,
      completedAt: data.completedAt.present ? data.completedAt.value : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CloudDayRow(')
          ..write('dateKey: $dateKey, ')
          ..write('score: $score, ')
          ..write('correct: $correct, ')
          ..write('verified: $verified, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(dateKey, score, correct, verified, completedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CloudDayRow &&
          other.dateKey == this.dateKey &&
          other.score == this.score &&
          other.correct == this.correct &&
          other.verified == this.verified &&
          other.completedAt == this.completedAt);
}

class CloudDaysCompanion extends UpdateCompanion<CloudDayRow> {
  final Value<String> dateKey;
  final Value<int> score;
  final Value<int> correct;
  final Value<bool> verified;
  final Value<DateTime> completedAt;
  final Value<int> rowid;
  const CloudDaysCompanion({
    this.dateKey = const Value.absent(),
    this.score = const Value.absent(),
    this.correct = const Value.absent(),
    this.verified = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  CloudDaysCompanion.insert({
    required String dateKey,
    required int score,
    required int correct,
    required bool verified,
    required DateTime completedAt,
    this.rowid = const Value.absent(),
  }) : dateKey = Value(dateKey),
       score = Value(score),
       correct = Value(correct),
       verified = Value(verified),
       completedAt = Value(completedAt);
  static Insertable<CloudDayRow> custom({
    Expression<String>? dateKey,
    Expression<int>? score,
    Expression<int>? correct,
    Expression<bool>? verified,
    Expression<DateTime>? completedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (dateKey != null) 'date_key': dateKey,
      if (score != null) 'score': score,
      if (correct != null) 'correct': correct,
      if (verified != null) 'verified': verified,
      if (completedAt != null) 'completed_at': completedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  CloudDaysCompanion copyWith({
    Value<String>? dateKey,
    Value<int>? score,
    Value<int>? correct,
    Value<bool>? verified,
    Value<DateTime>? completedAt,
    Value<int>? rowid,
  }) {
    return CloudDaysCompanion(
      dateKey: dateKey ?? this.dateKey,
      score: score ?? this.score,
      correct: correct ?? this.correct,
      verified: verified ?? this.verified,
      completedAt: completedAt ?? this.completedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (score.present) {
      map['score'] = Variable<int>(score.value);
    }
    if (correct.present) {
      map['correct'] = Variable<int>(correct.value);
    }
    if (verified.present) {
      map['verified'] = Variable<bool>(verified.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CloudDaysCompanion(')
          ..write('dateKey: $dateKey, ')
          ..write('score: $score, ')
          ..write('correct: $correct, ')
          ..write('verified: $verified, ')
          ..write('completedAt: $completedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PlaySessionsTable extends PlaySessions with TableInfo<$PlaySessionsTable, PlaySessionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlaySessionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
    'id',
    aliasedName,
    false,
    hasAutoIncrement: true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'),
  );
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _challengeCodeMeta = const VerificationMeta('challengeCode');
  @override
  late final GeneratedColumn<String> challengeCode = GeneratedColumn<String>(
    'challenge_code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _bankVersionMeta = const VerificationMeta('bankVersion');
  @override
  late final GeneratedColumn<String> bankVersion = GeneratedColumn<String>(
    'bank_version',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scoringVersionMeta = const VerificationMeta('scoringVersion');
  @override
  late final GeneratedColumn<int> scoringVersion = GeneratedColumn<int>(
    'scoring_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puzzleIdsMeta = const VerificationMeta('puzzleIds');
  @override
  late final GeneratedColumn<String> puzzleIds = GeneratedColumn<String>(
    'puzzle_ids',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _currentIndexMeta = const VerificationMeta('currentIndex');
  @override
  late final GeneratedColumn<int> currentIndex = GeneratedColumn<int>(
    'current_index',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentElapsedMsMeta = const VerificationMeta('currentElapsedMs');
  @override
  late final GeneratedColumn<int> currentElapsedMs = GeneratedColumn<int>(
    'current_elapsed_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _currentHintUsedMeta = const VerificationMeta('currentHintUsed');
  @override
  late final GeneratedColumn<bool> currentHintUsed = GeneratedColumn<bool>(
    'current_hint_used',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("current_hint_used" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _totalScoreMeta = const VerificationMeta('totalScore');
  @override
  late final GeneratedColumn<int> totalScore = GeneratedColumn<int>(
    'total_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<DateTime> startedAt = GeneratedColumn<DateTime>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta('completedAt');
  @override
  late final GeneratedColumn<DateTime> completedAt = GeneratedColumn<DateTime>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    kind,
    category,
    challengeCode,
    bankVersion,
    scoringVersion,
    puzzleIds,
    currentIndex,
    currentElapsedMs,
    currentHintUsed,
    status,
    totalScore,
    startedAt,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'play_sessions';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlaySessionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(_kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    } else if (isInserting) {
      context.missing(_kindMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('challenge_code')) {
      context.handle(
        _challengeCodeMeta,
        challengeCode.isAcceptableOrUnknown(data['challenge_code']!, _challengeCodeMeta),
      );
    }
    if (data.containsKey('bank_version')) {
      context.handle(
        _bankVersionMeta,
        bankVersion.isAcceptableOrUnknown(data['bank_version']!, _bankVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_bankVersionMeta);
    }
    if (data.containsKey('scoring_version')) {
      context.handle(
        _scoringVersionMeta,
        scoringVersion.isAcceptableOrUnknown(data['scoring_version']!, _scoringVersionMeta),
      );
    } else if (isInserting) {
      context.missing(_scoringVersionMeta);
    }
    if (data.containsKey('puzzle_ids')) {
      context.handle(
        _puzzleIdsMeta,
        puzzleIds.isAcceptableOrUnknown(data['puzzle_ids']!, _puzzleIdsMeta),
      );
    } else if (isInserting) {
      context.missing(_puzzleIdsMeta);
    }
    if (data.containsKey('current_index')) {
      context.handle(
        _currentIndexMeta,
        currentIndex.isAcceptableOrUnknown(data['current_index']!, _currentIndexMeta),
      );
    }
    if (data.containsKey('current_elapsed_ms')) {
      context.handle(
        _currentElapsedMsMeta,
        currentElapsedMs.isAcceptableOrUnknown(data['current_elapsed_ms']!, _currentElapsedMsMeta),
      );
    }
    if (data.containsKey('current_hint_used')) {
      context.handle(
        _currentHintUsedMeta,
        currentHintUsed.isAcceptableOrUnknown(data['current_hint_used']!, _currentHintUsedMeta),
      );
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta, status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    } else if (isInserting) {
      context.missing(_statusMeta);
    }
    if (data.containsKey('total_score')) {
      context.handle(
        _totalScoreMeta,
        totalScore.isAcceptableOrUnknown(data['total_score']!, _totalScoreMeta),
      );
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(data['completed_at']!, _completedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PlaySessionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlaySessionRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      kind: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      challengeCode: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}challenge_code'],
      ),
      bankVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}bank_version'],
      )!,
      scoringVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scoring_version'],
      )!,
      puzzleIds: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}puzzle_ids'],
      )!,
      currentIndex: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_index'],
      )!,
      currentElapsedMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}current_elapsed_ms'],
      )!,
      currentHintUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}current_hint_used'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      totalScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}total_score'],
      ),
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}started_at'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}completed_at'],
      ),
    );
  }

  @override
  $PlaySessionsTable createAlias(String alias) {
    return $PlaySessionsTable(attachedDatabase, alias);
  }
}

class PlaySessionRow extends DataClass implements Insertable<PlaySessionRow> {
  final int id;

  /// `practice` or `challenge`.
  final String kind;

  /// Practice category id, or null for Mixed practice and challenges.
  final String? category;

  /// Canonical challenge code (8 characters) for challenge plays.
  final String? challengeCode;
  final String bankVersion;
  final int scoringVersion;

  /// JSON array of puzzle IDs, in play order.
  final String puzzleIds;
  final int currentIndex;
  final int currentElapsedMs;

  /// A hint was taken on the current puzzle, saved so that leaving and
  /// resuming does not give the speed bonus back (schema v3).
  final bool currentHintUsed;

  /// `in_progress`, `completed` or `abandoned`.
  final String status;
  final int? totalScore;
  final DateTime startedAt;
  final DateTime? completedAt;
  const PlaySessionRow({
    required this.id,
    required this.kind,
    this.category,
    this.challengeCode,
    required this.bankVersion,
    required this.scoringVersion,
    required this.puzzleIds,
    required this.currentIndex,
    required this.currentElapsedMs,
    required this.currentHintUsed,
    required this.status,
    this.totalScore,
    required this.startedAt,
    this.completedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['kind'] = Variable<String>(kind);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || challengeCode != null) {
      map['challenge_code'] = Variable<String>(challengeCode);
    }
    map['bank_version'] = Variable<String>(bankVersion);
    map['scoring_version'] = Variable<int>(scoringVersion);
    map['puzzle_ids'] = Variable<String>(puzzleIds);
    map['current_index'] = Variable<int>(currentIndex);
    map['current_elapsed_ms'] = Variable<int>(currentElapsedMs);
    map['current_hint_used'] = Variable<bool>(currentHintUsed);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || totalScore != null) {
      map['total_score'] = Variable<int>(totalScore);
    }
    map['started_at'] = Variable<DateTime>(startedAt);
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<DateTime>(completedAt);
    }
    return map;
  }

  PlaySessionsCompanion toCompanion(bool nullToAbsent) {
    return PlaySessionsCompanion(
      id: Value(id),
      kind: Value(kind),
      category: category == null && nullToAbsent ? const Value.absent() : Value(category),
      challengeCode: challengeCode == null && nullToAbsent
          ? const Value.absent()
          : Value(challengeCode),
      bankVersion: Value(bankVersion),
      scoringVersion: Value(scoringVersion),
      puzzleIds: Value(puzzleIds),
      currentIndex: Value(currentIndex),
      currentElapsedMs: Value(currentElapsedMs),
      currentHintUsed: Value(currentHintUsed),
      status: Value(status),
      totalScore: totalScore == null && nullToAbsent ? const Value.absent() : Value(totalScore),
      startedAt: Value(startedAt),
      completedAt: completedAt == null && nullToAbsent ? const Value.absent() : Value(completedAt),
    );
  }

  factory PlaySessionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlaySessionRow(
      id: serializer.fromJson<int>(json['id']),
      kind: serializer.fromJson<String>(json['kind']),
      category: serializer.fromJson<String?>(json['category']),
      challengeCode: serializer.fromJson<String?>(json['challengeCode']),
      bankVersion: serializer.fromJson<String>(json['bankVersion']),
      scoringVersion: serializer.fromJson<int>(json['scoringVersion']),
      puzzleIds: serializer.fromJson<String>(json['puzzleIds']),
      currentIndex: serializer.fromJson<int>(json['currentIndex']),
      currentElapsedMs: serializer.fromJson<int>(json['currentElapsedMs']),
      currentHintUsed: serializer.fromJson<bool>(json['currentHintUsed']),
      status: serializer.fromJson<String>(json['status']),
      totalScore: serializer.fromJson<int?>(json['totalScore']),
      startedAt: serializer.fromJson<DateTime>(json['startedAt']),
      completedAt: serializer.fromJson<DateTime?>(json['completedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'kind': serializer.toJson<String>(kind),
      'category': serializer.toJson<String?>(category),
      'challengeCode': serializer.toJson<String?>(challengeCode),
      'bankVersion': serializer.toJson<String>(bankVersion),
      'scoringVersion': serializer.toJson<int>(scoringVersion),
      'puzzleIds': serializer.toJson<String>(puzzleIds),
      'currentIndex': serializer.toJson<int>(currentIndex),
      'currentElapsedMs': serializer.toJson<int>(currentElapsedMs),
      'currentHintUsed': serializer.toJson<bool>(currentHintUsed),
      'status': serializer.toJson<String>(status),
      'totalScore': serializer.toJson<int?>(totalScore),
      'startedAt': serializer.toJson<DateTime>(startedAt),
      'completedAt': serializer.toJson<DateTime?>(completedAt),
    };
  }

  PlaySessionRow copyWith({
    int? id,
    String? kind,
    Value<String?> category = const Value.absent(),
    Value<String?> challengeCode = const Value.absent(),
    String? bankVersion,
    int? scoringVersion,
    String? puzzleIds,
    int? currentIndex,
    int? currentElapsedMs,
    bool? currentHintUsed,
    String? status,
    Value<int?> totalScore = const Value.absent(),
    DateTime? startedAt,
    Value<DateTime?> completedAt = const Value.absent(),
  }) => PlaySessionRow(
    id: id ?? this.id,
    kind: kind ?? this.kind,
    category: category.present ? category.value : this.category,
    challengeCode: challengeCode.present ? challengeCode.value : this.challengeCode,
    bankVersion: bankVersion ?? this.bankVersion,
    scoringVersion: scoringVersion ?? this.scoringVersion,
    puzzleIds: puzzleIds ?? this.puzzleIds,
    currentIndex: currentIndex ?? this.currentIndex,
    currentElapsedMs: currentElapsedMs ?? this.currentElapsedMs,
    currentHintUsed: currentHintUsed ?? this.currentHintUsed,
    status: status ?? this.status,
    totalScore: totalScore.present ? totalScore.value : this.totalScore,
    startedAt: startedAt ?? this.startedAt,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
  );
  PlaySessionRow copyWithCompanion(PlaySessionsCompanion data) {
    return PlaySessionRow(
      id: data.id.present ? data.id.value : this.id,
      kind: data.kind.present ? data.kind.value : this.kind,
      category: data.category.present ? data.category.value : this.category,
      challengeCode: data.challengeCode.present ? data.challengeCode.value : this.challengeCode,
      bankVersion: data.bankVersion.present ? data.bankVersion.value : this.bankVersion,
      scoringVersion: data.scoringVersion.present ? data.scoringVersion.value : this.scoringVersion,
      puzzleIds: data.puzzleIds.present ? data.puzzleIds.value : this.puzzleIds,
      currentIndex: data.currentIndex.present ? data.currentIndex.value : this.currentIndex,
      currentElapsedMs: data.currentElapsedMs.present
          ? data.currentElapsedMs.value
          : this.currentElapsedMs,
      currentHintUsed: data.currentHintUsed.present
          ? data.currentHintUsed.value
          : this.currentHintUsed,
      status: data.status.present ? data.status.value : this.status,
      totalScore: data.totalScore.present ? data.totalScore.value : this.totalScore,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      completedAt: data.completedAt.present ? data.completedAt.value : this.completedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlaySessionRow(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('challengeCode: $challengeCode, ')
          ..write('bankVersion: $bankVersion, ')
          ..write('scoringVersion: $scoringVersion, ')
          ..write('puzzleIds: $puzzleIds, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('currentElapsedMs: $currentElapsedMs, ')
          ..write('currentHintUsed: $currentHintUsed, ')
          ..write('status: $status, ')
          ..write('totalScore: $totalScore, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    kind,
    category,
    challengeCode,
    bankVersion,
    scoringVersion,
    puzzleIds,
    currentIndex,
    currentElapsedMs,
    currentHintUsed,
    status,
    totalScore,
    startedAt,
    completedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlaySessionRow &&
          other.id == this.id &&
          other.kind == this.kind &&
          other.category == this.category &&
          other.challengeCode == this.challengeCode &&
          other.bankVersion == this.bankVersion &&
          other.scoringVersion == this.scoringVersion &&
          other.puzzleIds == this.puzzleIds &&
          other.currentIndex == this.currentIndex &&
          other.currentElapsedMs == this.currentElapsedMs &&
          other.currentHintUsed == this.currentHintUsed &&
          other.status == this.status &&
          other.totalScore == this.totalScore &&
          other.startedAt == this.startedAt &&
          other.completedAt == this.completedAt);
}

class PlaySessionsCompanion extends UpdateCompanion<PlaySessionRow> {
  final Value<int> id;
  final Value<String> kind;
  final Value<String?> category;
  final Value<String?> challengeCode;
  final Value<String> bankVersion;
  final Value<int> scoringVersion;
  final Value<String> puzzleIds;
  final Value<int> currentIndex;
  final Value<int> currentElapsedMs;
  final Value<bool> currentHintUsed;
  final Value<String> status;
  final Value<int?> totalScore;
  final Value<DateTime> startedAt;
  final Value<DateTime?> completedAt;
  const PlaySessionsCompanion({
    this.id = const Value.absent(),
    this.kind = const Value.absent(),
    this.category = const Value.absent(),
    this.challengeCode = const Value.absent(),
    this.bankVersion = const Value.absent(),
    this.scoringVersion = const Value.absent(),
    this.puzzleIds = const Value.absent(),
    this.currentIndex = const Value.absent(),
    this.currentElapsedMs = const Value.absent(),
    this.currentHintUsed = const Value.absent(),
    this.status = const Value.absent(),
    this.totalScore = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.completedAt = const Value.absent(),
  });
  PlaySessionsCompanion.insert({
    this.id = const Value.absent(),
    required String kind,
    this.category = const Value.absent(),
    this.challengeCode = const Value.absent(),
    required String bankVersion,
    required int scoringVersion,
    required String puzzleIds,
    this.currentIndex = const Value.absent(),
    this.currentElapsedMs = const Value.absent(),
    this.currentHintUsed = const Value.absent(),
    required String status,
    this.totalScore = const Value.absent(),
    required DateTime startedAt,
    this.completedAt = const Value.absent(),
  }) : kind = Value(kind),
       bankVersion = Value(bankVersion),
       scoringVersion = Value(scoringVersion),
       puzzleIds = Value(puzzleIds),
       status = Value(status),
       startedAt = Value(startedAt);
  static Insertable<PlaySessionRow> custom({
    Expression<int>? id,
    Expression<String>? kind,
    Expression<String>? category,
    Expression<String>? challengeCode,
    Expression<String>? bankVersion,
    Expression<int>? scoringVersion,
    Expression<String>? puzzleIds,
    Expression<int>? currentIndex,
    Expression<int>? currentElapsedMs,
    Expression<bool>? currentHintUsed,
    Expression<String>? status,
    Expression<int>? totalScore,
    Expression<DateTime>? startedAt,
    Expression<DateTime>? completedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (kind != null) 'kind': kind,
      if (category != null) 'category': category,
      if (challengeCode != null) 'challenge_code': challengeCode,
      if (bankVersion != null) 'bank_version': bankVersion,
      if (scoringVersion != null) 'scoring_version': scoringVersion,
      if (puzzleIds != null) 'puzzle_ids': puzzleIds,
      if (currentIndex != null) 'current_index': currentIndex,
      if (currentElapsedMs != null) 'current_elapsed_ms': currentElapsedMs,
      if (currentHintUsed != null) 'current_hint_used': currentHintUsed,
      if (status != null) 'status': status,
      if (totalScore != null) 'total_score': totalScore,
      if (startedAt != null) 'started_at': startedAt,
      if (completedAt != null) 'completed_at': completedAt,
    });
  }

  PlaySessionsCompanion copyWith({
    Value<int>? id,
    Value<String>? kind,
    Value<String?>? category,
    Value<String?>? challengeCode,
    Value<String>? bankVersion,
    Value<int>? scoringVersion,
    Value<String>? puzzleIds,
    Value<int>? currentIndex,
    Value<int>? currentElapsedMs,
    Value<bool>? currentHintUsed,
    Value<String>? status,
    Value<int?>? totalScore,
    Value<DateTime>? startedAt,
    Value<DateTime?>? completedAt,
  }) {
    return PlaySessionsCompanion(
      id: id ?? this.id,
      kind: kind ?? this.kind,
      category: category ?? this.category,
      challengeCode: challengeCode ?? this.challengeCode,
      bankVersion: bankVersion ?? this.bankVersion,
      scoringVersion: scoringVersion ?? this.scoringVersion,
      puzzleIds: puzzleIds ?? this.puzzleIds,
      currentIndex: currentIndex ?? this.currentIndex,
      currentElapsedMs: currentElapsedMs ?? this.currentElapsedMs,
      currentHintUsed: currentHintUsed ?? this.currentHintUsed,
      status: status ?? this.status,
      totalScore: totalScore ?? this.totalScore,
      startedAt: startedAt ?? this.startedAt,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (challengeCode.present) {
      map['challenge_code'] = Variable<String>(challengeCode.value);
    }
    if (bankVersion.present) {
      map['bank_version'] = Variable<String>(bankVersion.value);
    }
    if (scoringVersion.present) {
      map['scoring_version'] = Variable<int>(scoringVersion.value);
    }
    if (puzzleIds.present) {
      map['puzzle_ids'] = Variable<String>(puzzleIds.value);
    }
    if (currentIndex.present) {
      map['current_index'] = Variable<int>(currentIndex.value);
    }
    if (currentElapsedMs.present) {
      map['current_elapsed_ms'] = Variable<int>(currentElapsedMs.value);
    }
    if (currentHintUsed.present) {
      map['current_hint_used'] = Variable<bool>(currentHintUsed.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (totalScore.present) {
      map['total_score'] = Variable<int>(totalScore.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<DateTime>(startedAt.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<DateTime>(completedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlaySessionsCompanion(')
          ..write('id: $id, ')
          ..write('kind: $kind, ')
          ..write('category: $category, ')
          ..write('challengeCode: $challengeCode, ')
          ..write('bankVersion: $bankVersion, ')
          ..write('scoringVersion: $scoringVersion, ')
          ..write('puzzleIds: $puzzleIds, ')
          ..write('currentIndex: $currentIndex, ')
          ..write('currentElapsedMs: $currentElapsedMs, ')
          ..write('currentHintUsed: $currentHintUsed, ')
          ..write('status: $status, ')
          ..write('totalScore: $totalScore, ')
          ..write('startedAt: $startedAt, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }
}

class $PlayResultsTable extends PlayResults with TableInfo<$PlayResultsTable, PlayResultRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PlayResultsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES play_sessions (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _puzzleIdMeta = const VerificationMeta('puzzleId');
  @override
  late final GeneratedColumn<String> puzzleId = GeneratedColumn<String>(
    'puzzle_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cNumMeta = const VerificationMeta('cNum');
  @override
  late final GeneratedColumn<int> cNum = GeneratedColumn<int>(
    'c_num',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _cDenMeta = const VerificationMeta('cDen');
  @override
  late final GeneratedColumn<int> cDen = GeneratedColumn<int>(
    'c_den',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeMsMeta = const VerificationMeta('timeMs');
  @override
  late final GeneratedColumn<int> timeMs = GeneratedColumn<int>(
    'time_ms',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timedOutMeta = const VerificationMeta('timedOut');
  @override
  late final GeneratedColumn<bool> timedOut = GeneratedColumn<bool>(
    'timed_out',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("timed_out" IN (0, 1))'),
  );
  static const VerificationMeta _baseScoreMeta = const VerificationMeta('baseScore');
  @override
  late final GeneratedColumn<int> baseScore = GeneratedColumn<int>(
    'base_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _speedScoreMeta = const VerificationMeta('speedScore');
  @override
  late final GeneratedColumn<int> speedScore = GeneratedColumn<int>(
    'speed_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hintUsedMeta = const VerificationMeta('hintUsed');
  @override
  late final GeneratedColumn<bool> hintUsed = GeneratedColumn<bool>(
    'hint_used',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("hint_used" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _retriedMeta = const VerificationMeta('retried');
  @override
  late final GeneratedColumn<bool> retried = GeneratedColumn<bool>(
    'retried',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("retried" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _firstTryCorrectMeta = const VerificationMeta('firstTryCorrect');
  @override
  late final GeneratedColumn<bool> firstTryCorrect = GeneratedColumn<bool>(
    'first_try_correct',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("first_try_correct" IN (0, 1))'),
  );
  static const VerificationMeta _answerJsonMeta = const VerificationMeta('answerJson');
  @override
  late final GeneratedColumn<String> answerJson = GeneratedColumn<String>(
    'answer_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _dayKeyMeta = const VerificationMeta('dayKey');
  @override
  late final GeneratedColumn<String> dayKey = GeneratedColumn<String>(
    'day_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta('answeredAt');
  @override
  late final GeneratedColumn<DateTime> answeredAt = GeneratedColumn<DateTime>(
    'answered_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    position,
    puzzleId,
    category,
    cNum,
    cDen,
    timeMs,
    timedOut,
    baseScore,
    speedScore,
    hintUsed,
    retried,
    firstTryCorrect,
    answerJson,
    dayKey,
    answeredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'play_results';
  @override
  VerificationContext validateIntegrity(
    Insertable<PlayResultRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('puzzle_id')) {
      context.handle(
        _puzzleIdMeta,
        puzzleId.isAcceptableOrUnknown(data['puzzle_id']!, _puzzleIdMeta),
      );
    } else if (isInserting) {
      context.missing(_puzzleIdMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    } else if (isInserting) {
      context.missing(_categoryMeta);
    }
    if (data.containsKey('c_num')) {
      context.handle(_cNumMeta, cNum.isAcceptableOrUnknown(data['c_num']!, _cNumMeta));
    } else if (isInserting) {
      context.missing(_cNumMeta);
    }
    if (data.containsKey('c_den')) {
      context.handle(_cDenMeta, cDen.isAcceptableOrUnknown(data['c_den']!, _cDenMeta));
    } else if (isInserting) {
      context.missing(_cDenMeta);
    }
    if (data.containsKey('time_ms')) {
      context.handle(_timeMsMeta, timeMs.isAcceptableOrUnknown(data['time_ms']!, _timeMsMeta));
    } else if (isInserting) {
      context.missing(_timeMsMeta);
    }
    if (data.containsKey('timed_out')) {
      context.handle(
        _timedOutMeta,
        timedOut.isAcceptableOrUnknown(data['timed_out']!, _timedOutMeta),
      );
    } else if (isInserting) {
      context.missing(_timedOutMeta);
    }
    if (data.containsKey('base_score')) {
      context.handle(
        _baseScoreMeta,
        baseScore.isAcceptableOrUnknown(data['base_score']!, _baseScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_baseScoreMeta);
    }
    if (data.containsKey('speed_score')) {
      context.handle(
        _speedScoreMeta,
        speedScore.isAcceptableOrUnknown(data['speed_score']!, _speedScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_speedScoreMeta);
    }
    if (data.containsKey('hint_used')) {
      context.handle(
        _hintUsedMeta,
        hintUsed.isAcceptableOrUnknown(data['hint_used']!, _hintUsedMeta),
      );
    }
    if (data.containsKey('retried')) {
      context.handle(_retriedMeta, retried.isAcceptableOrUnknown(data['retried']!, _retriedMeta));
    }
    if (data.containsKey('first_try_correct')) {
      context.handle(
        _firstTryCorrectMeta,
        firstTryCorrect.isAcceptableOrUnknown(data['first_try_correct']!, _firstTryCorrectMeta),
      );
    } else if (isInserting) {
      context.missing(_firstTryCorrectMeta);
    }
    if (data.containsKey('answer_json')) {
      context.handle(
        _answerJsonMeta,
        answerJson.isAcceptableOrUnknown(data['answer_json']!, _answerJsonMeta),
      );
    }
    if (data.containsKey('day_key')) {
      context.handle(_dayKeyMeta, dayKey.isAcceptableOrUnknown(data['day_key']!, _dayKeyMeta));
    } else if (isInserting) {
      context.missing(_dayKeyMeta);
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_answeredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, position};
  @override
  PlayResultRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PlayResultRow(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      puzzleId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}puzzle_id'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      )!,
      cNum: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}c_num'])!,
      cDen: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}c_den'])!,
      timeMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}time_ms'],
      )!,
      timedOut: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}timed_out'],
      )!,
      baseScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}base_score'],
      )!,
      speedScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}speed_score'],
      )!,
      hintUsed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hint_used'],
      )!,
      retried: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}retried'],
      )!,
      firstTryCorrect: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}first_try_correct'],
      )!,
      answerJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_json'],
      ),
      dayKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}day_key'],
      )!,
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}answered_at'],
      )!,
    );
  }

  @override
  $PlayResultsTable createAlias(String alias) {
    return $PlayResultsTable(attachedDatabase, alias);
  }
}

class PlayResultRow extends DataClass implements Insertable<PlayResultRow> {
  final int sessionId;
  final int position;
  final String puzzleId;
  final String category;
  final int cNum;
  final int cDen;
  final int timeMs;
  final bool timedOut;
  final int baseScore;
  final int speedScore;

  /// A hint was used: the speed bonus is 0 (GDD §5).
  final bool hintUsed;

  /// The stored result is from the one allowed retry (speed bonus 0).
  final bool retried;

  /// Fully correct on the first attempt (accuracy counts this).
  final bool firstTryCorrect;
  final String? answerJson;

  /// UTC day of the answer, for the 100 XP/day practice cap.
  final String dayKey;
  final DateTime answeredAt;
  const PlayResultRow({
    required this.sessionId,
    required this.position,
    required this.puzzleId,
    required this.category,
    required this.cNum,
    required this.cDen,
    required this.timeMs,
    required this.timedOut,
    required this.baseScore,
    required this.speedScore,
    required this.hintUsed,
    required this.retried,
    required this.firstTryCorrect,
    this.answerJson,
    required this.dayKey,
    required this.answeredAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<int>(sessionId);
    map['position'] = Variable<int>(position);
    map['puzzle_id'] = Variable<String>(puzzleId);
    map['category'] = Variable<String>(category);
    map['c_num'] = Variable<int>(cNum);
    map['c_den'] = Variable<int>(cDen);
    map['time_ms'] = Variable<int>(timeMs);
    map['timed_out'] = Variable<bool>(timedOut);
    map['base_score'] = Variable<int>(baseScore);
    map['speed_score'] = Variable<int>(speedScore);
    map['hint_used'] = Variable<bool>(hintUsed);
    map['retried'] = Variable<bool>(retried);
    map['first_try_correct'] = Variable<bool>(firstTryCorrect);
    if (!nullToAbsent || answerJson != null) {
      map['answer_json'] = Variable<String>(answerJson);
    }
    map['day_key'] = Variable<String>(dayKey);
    map['answered_at'] = Variable<DateTime>(answeredAt);
    return map;
  }

  PlayResultsCompanion toCompanion(bool nullToAbsent) {
    return PlayResultsCompanion(
      sessionId: Value(sessionId),
      position: Value(position),
      puzzleId: Value(puzzleId),
      category: Value(category),
      cNum: Value(cNum),
      cDen: Value(cDen),
      timeMs: Value(timeMs),
      timedOut: Value(timedOut),
      baseScore: Value(baseScore),
      speedScore: Value(speedScore),
      hintUsed: Value(hintUsed),
      retried: Value(retried),
      firstTryCorrect: Value(firstTryCorrect),
      answerJson: answerJson == null && nullToAbsent ? const Value.absent() : Value(answerJson),
      dayKey: Value(dayKey),
      answeredAt: Value(answeredAt),
    );
  }

  factory PlayResultRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PlayResultRow(
      sessionId: serializer.fromJson<int>(json['sessionId']),
      position: serializer.fromJson<int>(json['position']),
      puzzleId: serializer.fromJson<String>(json['puzzleId']),
      category: serializer.fromJson<String>(json['category']),
      cNum: serializer.fromJson<int>(json['cNum']),
      cDen: serializer.fromJson<int>(json['cDen']),
      timeMs: serializer.fromJson<int>(json['timeMs']),
      timedOut: serializer.fromJson<bool>(json['timedOut']),
      baseScore: serializer.fromJson<int>(json['baseScore']),
      speedScore: serializer.fromJson<int>(json['speedScore']),
      hintUsed: serializer.fromJson<bool>(json['hintUsed']),
      retried: serializer.fromJson<bool>(json['retried']),
      firstTryCorrect: serializer.fromJson<bool>(json['firstTryCorrect']),
      answerJson: serializer.fromJson<String?>(json['answerJson']),
      dayKey: serializer.fromJson<String>(json['dayKey']),
      answeredAt: serializer.fromJson<DateTime>(json['answeredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<int>(sessionId),
      'position': serializer.toJson<int>(position),
      'puzzleId': serializer.toJson<String>(puzzleId),
      'category': serializer.toJson<String>(category),
      'cNum': serializer.toJson<int>(cNum),
      'cDen': serializer.toJson<int>(cDen),
      'timeMs': serializer.toJson<int>(timeMs),
      'timedOut': serializer.toJson<bool>(timedOut),
      'baseScore': serializer.toJson<int>(baseScore),
      'speedScore': serializer.toJson<int>(speedScore),
      'hintUsed': serializer.toJson<bool>(hintUsed),
      'retried': serializer.toJson<bool>(retried),
      'firstTryCorrect': serializer.toJson<bool>(firstTryCorrect),
      'answerJson': serializer.toJson<String?>(answerJson),
      'dayKey': serializer.toJson<String>(dayKey),
      'answeredAt': serializer.toJson<DateTime>(answeredAt),
    };
  }

  PlayResultRow copyWith({
    int? sessionId,
    int? position,
    String? puzzleId,
    String? category,
    int? cNum,
    int? cDen,
    int? timeMs,
    bool? timedOut,
    int? baseScore,
    int? speedScore,
    bool? hintUsed,
    bool? retried,
    bool? firstTryCorrect,
    Value<String?> answerJson = const Value.absent(),
    String? dayKey,
    DateTime? answeredAt,
  }) => PlayResultRow(
    sessionId: sessionId ?? this.sessionId,
    position: position ?? this.position,
    puzzleId: puzzleId ?? this.puzzleId,
    category: category ?? this.category,
    cNum: cNum ?? this.cNum,
    cDen: cDen ?? this.cDen,
    timeMs: timeMs ?? this.timeMs,
    timedOut: timedOut ?? this.timedOut,
    baseScore: baseScore ?? this.baseScore,
    speedScore: speedScore ?? this.speedScore,
    hintUsed: hintUsed ?? this.hintUsed,
    retried: retried ?? this.retried,
    firstTryCorrect: firstTryCorrect ?? this.firstTryCorrect,
    answerJson: answerJson.present ? answerJson.value : this.answerJson,
    dayKey: dayKey ?? this.dayKey,
    answeredAt: answeredAt ?? this.answeredAt,
  );
  PlayResultRow copyWithCompanion(PlayResultsCompanion data) {
    return PlayResultRow(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      position: data.position.present ? data.position.value : this.position,
      puzzleId: data.puzzleId.present ? data.puzzleId.value : this.puzzleId,
      category: data.category.present ? data.category.value : this.category,
      cNum: data.cNum.present ? data.cNum.value : this.cNum,
      cDen: data.cDen.present ? data.cDen.value : this.cDen,
      timeMs: data.timeMs.present ? data.timeMs.value : this.timeMs,
      timedOut: data.timedOut.present ? data.timedOut.value : this.timedOut,
      baseScore: data.baseScore.present ? data.baseScore.value : this.baseScore,
      speedScore: data.speedScore.present ? data.speedScore.value : this.speedScore,
      hintUsed: data.hintUsed.present ? data.hintUsed.value : this.hintUsed,
      retried: data.retried.present ? data.retried.value : this.retried,
      firstTryCorrect: data.firstTryCorrect.present
          ? data.firstTryCorrect.value
          : this.firstTryCorrect,
      answerJson: data.answerJson.present ? data.answerJson.value : this.answerJson,
      dayKey: data.dayKey.present ? data.dayKey.value : this.dayKey,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PlayResultRow(')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('puzzleId: $puzzleId, ')
          ..write('category: $category, ')
          ..write('cNum: $cNum, ')
          ..write('cDen: $cDen, ')
          ..write('timeMs: $timeMs, ')
          ..write('timedOut: $timedOut, ')
          ..write('baseScore: $baseScore, ')
          ..write('speedScore: $speedScore, ')
          ..write('hintUsed: $hintUsed, ')
          ..write('retried: $retried, ')
          ..write('firstTryCorrect: $firstTryCorrect, ')
          ..write('answerJson: $answerJson, ')
          ..write('dayKey: $dayKey, ')
          ..write('answeredAt: $answeredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    sessionId,
    position,
    puzzleId,
    category,
    cNum,
    cDen,
    timeMs,
    timedOut,
    baseScore,
    speedScore,
    hintUsed,
    retried,
    firstTryCorrect,
    answerJson,
    dayKey,
    answeredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PlayResultRow &&
          other.sessionId == this.sessionId &&
          other.position == this.position &&
          other.puzzleId == this.puzzleId &&
          other.category == this.category &&
          other.cNum == this.cNum &&
          other.cDen == this.cDen &&
          other.timeMs == this.timeMs &&
          other.timedOut == this.timedOut &&
          other.baseScore == this.baseScore &&
          other.speedScore == this.speedScore &&
          other.hintUsed == this.hintUsed &&
          other.retried == this.retried &&
          other.firstTryCorrect == this.firstTryCorrect &&
          other.answerJson == this.answerJson &&
          other.dayKey == this.dayKey &&
          other.answeredAt == this.answeredAt);
}

class PlayResultsCompanion extends UpdateCompanion<PlayResultRow> {
  final Value<int> sessionId;
  final Value<int> position;
  final Value<String> puzzleId;
  final Value<String> category;
  final Value<int> cNum;
  final Value<int> cDen;
  final Value<int> timeMs;
  final Value<bool> timedOut;
  final Value<int> baseScore;
  final Value<int> speedScore;
  final Value<bool> hintUsed;
  final Value<bool> retried;
  final Value<bool> firstTryCorrect;
  final Value<String?> answerJson;
  final Value<String> dayKey;
  final Value<DateTime> answeredAt;
  final Value<int> rowid;
  const PlayResultsCompanion({
    this.sessionId = const Value.absent(),
    this.position = const Value.absent(),
    this.puzzleId = const Value.absent(),
    this.category = const Value.absent(),
    this.cNum = const Value.absent(),
    this.cDen = const Value.absent(),
    this.timeMs = const Value.absent(),
    this.timedOut = const Value.absent(),
    this.baseScore = const Value.absent(),
    this.speedScore = const Value.absent(),
    this.hintUsed = const Value.absent(),
    this.retried = const Value.absent(),
    this.firstTryCorrect = const Value.absent(),
    this.answerJson = const Value.absent(),
    this.dayKey = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PlayResultsCompanion.insert({
    required int sessionId,
    required int position,
    required String puzzleId,
    required String category,
    required int cNum,
    required int cDen,
    required int timeMs,
    required bool timedOut,
    required int baseScore,
    required int speedScore,
    this.hintUsed = const Value.absent(),
    this.retried = const Value.absent(),
    required bool firstTryCorrect,
    this.answerJson = const Value.absent(),
    required String dayKey,
    required DateTime answeredAt,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       position = Value(position),
       puzzleId = Value(puzzleId),
       category = Value(category),
       cNum = Value(cNum),
       cDen = Value(cDen),
       timeMs = Value(timeMs),
       timedOut = Value(timedOut),
       baseScore = Value(baseScore),
       speedScore = Value(speedScore),
       firstTryCorrect = Value(firstTryCorrect),
       dayKey = Value(dayKey),
       answeredAt = Value(answeredAt);
  static Insertable<PlayResultRow> custom({
    Expression<int>? sessionId,
    Expression<int>? position,
    Expression<String>? puzzleId,
    Expression<String>? category,
    Expression<int>? cNum,
    Expression<int>? cDen,
    Expression<int>? timeMs,
    Expression<bool>? timedOut,
    Expression<int>? baseScore,
    Expression<int>? speedScore,
    Expression<bool>? hintUsed,
    Expression<bool>? retried,
    Expression<bool>? firstTryCorrect,
    Expression<String>? answerJson,
    Expression<String>? dayKey,
    Expression<DateTime>? answeredAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (position != null) 'position': position,
      if (puzzleId != null) 'puzzle_id': puzzleId,
      if (category != null) 'category': category,
      if (cNum != null) 'c_num': cNum,
      if (cDen != null) 'c_den': cDen,
      if (timeMs != null) 'time_ms': timeMs,
      if (timedOut != null) 'timed_out': timedOut,
      if (baseScore != null) 'base_score': baseScore,
      if (speedScore != null) 'speed_score': speedScore,
      if (hintUsed != null) 'hint_used': hintUsed,
      if (retried != null) 'retried': retried,
      if (firstTryCorrect != null) 'first_try_correct': firstTryCorrect,
      if (answerJson != null) 'answer_json': answerJson,
      if (dayKey != null) 'day_key': dayKey,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PlayResultsCompanion copyWith({
    Value<int>? sessionId,
    Value<int>? position,
    Value<String>? puzzleId,
    Value<String>? category,
    Value<int>? cNum,
    Value<int>? cDen,
    Value<int>? timeMs,
    Value<bool>? timedOut,
    Value<int>? baseScore,
    Value<int>? speedScore,
    Value<bool>? hintUsed,
    Value<bool>? retried,
    Value<bool>? firstTryCorrect,
    Value<String?>? answerJson,
    Value<String>? dayKey,
    Value<DateTime>? answeredAt,
    Value<int>? rowid,
  }) {
    return PlayResultsCompanion(
      sessionId: sessionId ?? this.sessionId,
      position: position ?? this.position,
      puzzleId: puzzleId ?? this.puzzleId,
      category: category ?? this.category,
      cNum: cNum ?? this.cNum,
      cDen: cDen ?? this.cDen,
      timeMs: timeMs ?? this.timeMs,
      timedOut: timedOut ?? this.timedOut,
      baseScore: baseScore ?? this.baseScore,
      speedScore: speedScore ?? this.speedScore,
      hintUsed: hintUsed ?? this.hintUsed,
      retried: retried ?? this.retried,
      firstTryCorrect: firstTryCorrect ?? this.firstTryCorrect,
      answerJson: answerJson ?? this.answerJson,
      dayKey: dayKey ?? this.dayKey,
      answeredAt: answeredAt ?? this.answeredAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (puzzleId.present) {
      map['puzzle_id'] = Variable<String>(puzzleId.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (cNum.present) {
      map['c_num'] = Variable<int>(cNum.value);
    }
    if (cDen.present) {
      map['c_den'] = Variable<int>(cDen.value);
    }
    if (timeMs.present) {
      map['time_ms'] = Variable<int>(timeMs.value);
    }
    if (timedOut.present) {
      map['timed_out'] = Variable<bool>(timedOut.value);
    }
    if (baseScore.present) {
      map['base_score'] = Variable<int>(baseScore.value);
    }
    if (speedScore.present) {
      map['speed_score'] = Variable<int>(speedScore.value);
    }
    if (hintUsed.present) {
      map['hint_used'] = Variable<bool>(hintUsed.value);
    }
    if (retried.present) {
      map['retried'] = Variable<bool>(retried.value);
    }
    if (firstTryCorrect.present) {
      map['first_try_correct'] = Variable<bool>(firstTryCorrect.value);
    }
    if (answerJson.present) {
      map['answer_json'] = Variable<String>(answerJson.value);
    }
    if (dayKey.present) {
      map['day_key'] = Variable<String>(dayKey.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<DateTime>(answeredAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PlayResultsCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('position: $position, ')
          ..write('puzzleId: $puzzleId, ')
          ..write('category: $category, ')
          ..write('cNum: $cNum, ')
          ..write('cDen: $cDen, ')
          ..write('timeMs: $timeMs, ')
          ..write('timedOut: $timedOut, ')
          ..write('baseScore: $baseScore, ')
          ..write('speedScore: $speedScore, ')
          ..write('hintUsed: $hintUsed, ')
          ..write('retried: $retried, ')
          ..write('firstTryCorrect: $firstTryCorrect, ')
          ..write('answerJson: $answerJson, ')
          ..write('dayKey: $dayKey, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ChallengesTable extends Challenges with TableInfo<$ChallengesTable, ChallengeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ChallengesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bankMajorMeta = const VerificationMeta('bankMajor');
  @override
  late final GeneratedColumn<int> bankMajor = GeneratedColumn<int>(
    'bank_major',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _seedMeta = const VerificationMeta('seed');
  @override
  late final GeneratedColumn<int> seed = GeneratedColumn<int>(
    'seed',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _claimedScoreMeta = const VerificationMeta('claimedScore');
  @override
  late final GeneratedColumn<int> claimedScore = GeneratedColumn<int>(
    'claimed_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta('sessionId');
  @override
  late final GeneratedColumn<int> sessionId = GeneratedColumn<int>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('REFERENCES play_sessions (id)'),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sharedAtMeta = const VerificationMeta('sharedAt');
  @override
  late final GeneratedColumn<DateTime> sharedAt = GeneratedColumn<DateTime>(
    'shared_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    code,
    role,
    bankMajor,
    seed,
    claimedScore,
    sessionId,
    createdAt,
    sharedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'challenges';
  @override
  VerificationContext validateIntegrity(
    Insertable<ChallengeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(_codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('role')) {
      context.handle(_roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('bank_major')) {
      context.handle(
        _bankMajorMeta,
        bankMajor.isAcceptableOrUnknown(data['bank_major']!, _bankMajorMeta),
      );
    } else if (isInserting) {
      context.missing(_bankMajorMeta);
    }
    if (data.containsKey('seed')) {
      context.handle(_seedMeta, seed.isAcceptableOrUnknown(data['seed']!, _seedMeta));
    } else if (isInserting) {
      context.missing(_seedMeta);
    }
    if (data.containsKey('claimed_score')) {
      context.handle(
        _claimedScoreMeta,
        claimedScore.isAcceptableOrUnknown(data['claimed_score']!, _claimedScoreMeta),
      );
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('shared_at')) {
      context.handle(
        _sharedAtMeta,
        sharedAt.isAcceptableOrUnknown(data['shared_at']!, _sharedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  ChallengeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ChallengeRow(
      code: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      role: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      bankMajor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bank_major'],
      )!,
      seed: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}seed'])!,
      claimedScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}claimed_score'],
      ),
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      sharedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shared_at'],
      ),
    );
  }

  @override
  $ChallengesTable createAlias(String alias) {
    return $ChallengesTable(attachedDatabase, alias);
  }
}

class ChallengeRow extends DataClass implements Insertable<ChallengeRow> {
  /// Canonical 8-character code.
  final String code;

  /// `created` (by this player) or `received`.
  final String role;
  final int bankMajor;
  final int seed;

  /// The other player's claimed score from the share text (received
  /// challenges only). Always shown as unverified.
  final int? claimedScore;
  final int? sessionId;
  final DateTime createdAt;

  /// When the creator first shared or copied the code.
  final DateTime? sharedAt;
  const ChallengeRow({
    required this.code,
    required this.role,
    required this.bankMajor,
    required this.seed,
    this.claimedScore,
    this.sessionId,
    required this.createdAt,
    this.sharedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['role'] = Variable<String>(role);
    map['bank_major'] = Variable<int>(bankMajor);
    map['seed'] = Variable<int>(seed);
    if (!nullToAbsent || claimedScore != null) {
      map['claimed_score'] = Variable<int>(claimedScore);
    }
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<int>(sessionId);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    if (!nullToAbsent || sharedAt != null) {
      map['shared_at'] = Variable<DateTime>(sharedAt);
    }
    return map;
  }

  ChallengesCompanion toCompanion(bool nullToAbsent) {
    return ChallengesCompanion(
      code: Value(code),
      role: Value(role),
      bankMajor: Value(bankMajor),
      seed: Value(seed),
      claimedScore: claimedScore == null && nullToAbsent
          ? const Value.absent()
          : Value(claimedScore),
      sessionId: sessionId == null && nullToAbsent ? const Value.absent() : Value(sessionId),
      createdAt: Value(createdAt),
      sharedAt: sharedAt == null && nullToAbsent ? const Value.absent() : Value(sharedAt),
    );
  }

  factory ChallengeRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ChallengeRow(
      code: serializer.fromJson<String>(json['code']),
      role: serializer.fromJson<String>(json['role']),
      bankMajor: serializer.fromJson<int>(json['bankMajor']),
      seed: serializer.fromJson<int>(json['seed']),
      claimedScore: serializer.fromJson<int?>(json['claimedScore']),
      sessionId: serializer.fromJson<int?>(json['sessionId']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      sharedAt: serializer.fromJson<DateTime?>(json['sharedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'role': serializer.toJson<String>(role),
      'bankMajor': serializer.toJson<int>(bankMajor),
      'seed': serializer.toJson<int>(seed),
      'claimedScore': serializer.toJson<int?>(claimedScore),
      'sessionId': serializer.toJson<int?>(sessionId),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'sharedAt': serializer.toJson<DateTime?>(sharedAt),
    };
  }

  ChallengeRow copyWith({
    String? code,
    String? role,
    int? bankMajor,
    int? seed,
    Value<int?> claimedScore = const Value.absent(),
    Value<int?> sessionId = const Value.absent(),
    DateTime? createdAt,
    Value<DateTime?> sharedAt = const Value.absent(),
  }) => ChallengeRow(
    code: code ?? this.code,
    role: role ?? this.role,
    bankMajor: bankMajor ?? this.bankMajor,
    seed: seed ?? this.seed,
    claimedScore: claimedScore.present ? claimedScore.value : this.claimedScore,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    createdAt: createdAt ?? this.createdAt,
    sharedAt: sharedAt.present ? sharedAt.value : this.sharedAt,
  );
  ChallengeRow copyWithCompanion(ChallengesCompanion data) {
    return ChallengeRow(
      code: data.code.present ? data.code.value : this.code,
      role: data.role.present ? data.role.value : this.role,
      bankMajor: data.bankMajor.present ? data.bankMajor.value : this.bankMajor,
      seed: data.seed.present ? data.seed.value : this.seed,
      claimedScore: data.claimedScore.present ? data.claimedScore.value : this.claimedScore,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      sharedAt: data.sharedAt.present ? data.sharedAt.value : this.sharedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ChallengeRow(')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('bankMajor: $bankMajor, ')
          ..write('seed: $seed, ')
          ..write('claimedScore: $claimedScore, ')
          ..write('sessionId: $sessionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('sharedAt: $sharedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(code, role, bankMajor, seed, claimedScore, sessionId, createdAt, sharedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ChallengeRow &&
          other.code == this.code &&
          other.role == this.role &&
          other.bankMajor == this.bankMajor &&
          other.seed == this.seed &&
          other.claimedScore == this.claimedScore &&
          other.sessionId == this.sessionId &&
          other.createdAt == this.createdAt &&
          other.sharedAt == this.sharedAt);
}

class ChallengesCompanion extends UpdateCompanion<ChallengeRow> {
  final Value<String> code;
  final Value<String> role;
  final Value<int> bankMajor;
  final Value<int> seed;
  final Value<int?> claimedScore;
  final Value<int?> sessionId;
  final Value<DateTime> createdAt;
  final Value<DateTime?> sharedAt;
  final Value<int> rowid;
  const ChallengesCompanion({
    this.code = const Value.absent(),
    this.role = const Value.absent(),
    this.bankMajor = const Value.absent(),
    this.seed = const Value.absent(),
    this.claimedScore = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.sharedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ChallengesCompanion.insert({
    required String code,
    required String role,
    required int bankMajor,
    required int seed,
    this.claimedScore = const Value.absent(),
    this.sessionId = const Value.absent(),
    required DateTime createdAt,
    this.sharedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       role = Value(role),
       bankMajor = Value(bankMajor),
       seed = Value(seed),
       createdAt = Value(createdAt);
  static Insertable<ChallengeRow> custom({
    Expression<String>? code,
    Expression<String>? role,
    Expression<int>? bankMajor,
    Expression<int>? seed,
    Expression<int>? claimedScore,
    Expression<int>? sessionId,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? sharedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (role != null) 'role': role,
      if (bankMajor != null) 'bank_major': bankMajor,
      if (seed != null) 'seed': seed,
      if (claimedScore != null) 'claimed_score': claimedScore,
      if (sessionId != null) 'session_id': sessionId,
      if (createdAt != null) 'created_at': createdAt,
      if (sharedAt != null) 'shared_at': sharedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ChallengesCompanion copyWith({
    Value<String>? code,
    Value<String>? role,
    Value<int>? bankMajor,
    Value<int>? seed,
    Value<int?>? claimedScore,
    Value<int?>? sessionId,
    Value<DateTime>? createdAt,
    Value<DateTime?>? sharedAt,
    Value<int>? rowid,
  }) {
    return ChallengesCompanion(
      code: code ?? this.code,
      role: role ?? this.role,
      bankMajor: bankMajor ?? this.bankMajor,
      seed: seed ?? this.seed,
      claimedScore: claimedScore ?? this.claimedScore,
      sessionId: sessionId ?? this.sessionId,
      createdAt: createdAt ?? this.createdAt,
      sharedAt: sharedAt ?? this.sharedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (bankMajor.present) {
      map['bank_major'] = Variable<int>(bankMajor.value);
    }
    if (seed.present) {
      map['seed'] = Variable<int>(seed.value);
    }
    if (claimedScore.present) {
      map['claimed_score'] = Variable<int>(claimedScore.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<int>(sessionId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (sharedAt.present) {
      map['shared_at'] = Variable<DateTime>(sharedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ChallengesCompanion(')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('bankMajor: $bankMajor, ')
          ..write('seed: $seed, ')
          ..write('claimedScore: $claimedScore, ')
          ..write('sessionId: $sessionId, ')
          ..write('createdAt: $createdAt, ')
          ..write('sharedAt: $sharedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $VerifiedChallengesTable extends VerifiedChallenges
    with TableInfo<$VerifiedChallengesTable, VerifiedChallengeRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VerifiedChallengesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _roleMeta = const VerificationMeta('role');
  @override
  late final GeneratedColumn<String> role = GeneratedColumn<String>(
    'role',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _dateKeyMeta = const VerificationMeta('dateKey');
  @override
  late final GeneratedColumn<String> dateKey = GeneratedColumn<String>(
    'date_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creatorNameMeta = const VerificationMeta('creatorName');
  @override
  late final GeneratedColumn<String> creatorName = GeneratedColumn<String>(
    'creator_name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _creatorScoreMeta = const VerificationMeta('creatorScore');
  @override
  late final GeneratedColumn<int> creatorScore = GeneratedColumn<int>(
    'creator_score',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _myScoreMeta = const VerificationMeta('myScore');
  @override
  late final GeneratedColumn<int> myScore = GeneratedColumn<int>(
    'my_score',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _expiresAtMeta = const VerificationMeta('expiresAt');
  @override
  late final GeneratedColumn<DateTime> expiresAt = GeneratedColumn<DateTime>(
    'expires_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _addedAtMeta = const VerificationMeta('addedAt');
  @override
  late final GeneratedColumn<DateTime> addedAt = GeneratedColumn<DateTime>(
    'added_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sharedAtMeta = const VerificationMeta('sharedAt');
  @override
  late final GeneratedColumn<DateTime> sharedAt = GeneratedColumn<DateTime>(
    'shared_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    code,
    role,
    dateKey,
    creatorName,
    creatorScore,
    myScore,
    expiresAt,
    addedAt,
    sharedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'verified_challenges';
  @override
  VerificationContext validateIntegrity(
    Insertable<VerifiedChallengeRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('code')) {
      context.handle(_codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    } else if (isInserting) {
      context.missing(_codeMeta);
    }
    if (data.containsKey('role')) {
      context.handle(_roleMeta, role.isAcceptableOrUnknown(data['role']!, _roleMeta));
    } else if (isInserting) {
      context.missing(_roleMeta);
    }
    if (data.containsKey('date_key')) {
      context.handle(_dateKeyMeta, dateKey.isAcceptableOrUnknown(data['date_key']!, _dateKeyMeta));
    } else if (isInserting) {
      context.missing(_dateKeyMeta);
    }
    if (data.containsKey('creator_name')) {
      context.handle(
        _creatorNameMeta,
        creatorName.isAcceptableOrUnknown(data['creator_name']!, _creatorNameMeta),
      );
    } else if (isInserting) {
      context.missing(_creatorNameMeta);
    }
    if (data.containsKey('creator_score')) {
      context.handle(
        _creatorScoreMeta,
        creatorScore.isAcceptableOrUnknown(data['creator_score']!, _creatorScoreMeta),
      );
    } else if (isInserting) {
      context.missing(_creatorScoreMeta);
    }
    if (data.containsKey('my_score')) {
      context.handle(_myScoreMeta, myScore.isAcceptableOrUnknown(data['my_score']!, _myScoreMeta));
    }
    if (data.containsKey('expires_at')) {
      context.handle(
        _expiresAtMeta,
        expiresAt.isAcceptableOrUnknown(data['expires_at']!, _expiresAtMeta),
      );
    } else if (isInserting) {
      context.missing(_expiresAtMeta);
    }
    if (data.containsKey('added_at')) {
      context.handle(_addedAtMeta, addedAt.isAcceptableOrUnknown(data['added_at']!, _addedAtMeta));
    } else if (isInserting) {
      context.missing(_addedAtMeta);
    }
    if (data.containsKey('shared_at')) {
      context.handle(
        _sharedAtMeta,
        sharedAt.isAcceptableOrUnknown(data['shared_at']!, _sharedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {code};
  @override
  VerifiedChallengeRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VerifiedChallengeRow(
      code: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}code'])!,
      role: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}role'])!,
      dateKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}date_key'],
      )!,
      creatorName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}creator_name'],
      )!,
      creatorScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}creator_score'],
      )!,
      myScore: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}my_score'],
      ),
      expiresAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}expires_at'],
      )!,
      addedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}added_at'],
      )!,
      sharedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}shared_at'],
      ),
    );
  }

  @override
  $VerifiedChallengesTable createAlias(String alias) {
    return $VerifiedChallengesTable(attachedDatabase, alias);
  }
}

class VerifiedChallengeRow extends DataClass implements Insertable<VerifiedChallengeRow> {
  /// 8 characters, first one G–Z (never a valid offline code).
  final String code;

  /// `created` or `received`.
  final String role;
  final String dateKey;
  final String creatorName;
  final int creatorScore;
  final int? myScore;
  final DateTime expiresAt;
  final DateTime addedAt;

  /// When the creator first shared the code.
  final DateTime? sharedAt;
  const VerifiedChallengeRow({
    required this.code,
    required this.role,
    required this.dateKey,
    required this.creatorName,
    required this.creatorScore,
    this.myScore,
    required this.expiresAt,
    required this.addedAt,
    this.sharedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['code'] = Variable<String>(code);
    map['role'] = Variable<String>(role);
    map['date_key'] = Variable<String>(dateKey);
    map['creator_name'] = Variable<String>(creatorName);
    map['creator_score'] = Variable<int>(creatorScore);
    if (!nullToAbsent || myScore != null) {
      map['my_score'] = Variable<int>(myScore);
    }
    map['expires_at'] = Variable<DateTime>(expiresAt);
    map['added_at'] = Variable<DateTime>(addedAt);
    if (!nullToAbsent || sharedAt != null) {
      map['shared_at'] = Variable<DateTime>(sharedAt);
    }
    return map;
  }

  VerifiedChallengesCompanion toCompanion(bool nullToAbsent) {
    return VerifiedChallengesCompanion(
      code: Value(code),
      role: Value(role),
      dateKey: Value(dateKey),
      creatorName: Value(creatorName),
      creatorScore: Value(creatorScore),
      myScore: myScore == null && nullToAbsent ? const Value.absent() : Value(myScore),
      expiresAt: Value(expiresAt),
      addedAt: Value(addedAt),
      sharedAt: sharedAt == null && nullToAbsent ? const Value.absent() : Value(sharedAt),
    );
  }

  factory VerifiedChallengeRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VerifiedChallengeRow(
      code: serializer.fromJson<String>(json['code']),
      role: serializer.fromJson<String>(json['role']),
      dateKey: serializer.fromJson<String>(json['dateKey']),
      creatorName: serializer.fromJson<String>(json['creatorName']),
      creatorScore: serializer.fromJson<int>(json['creatorScore']),
      myScore: serializer.fromJson<int?>(json['myScore']),
      expiresAt: serializer.fromJson<DateTime>(json['expiresAt']),
      addedAt: serializer.fromJson<DateTime>(json['addedAt']),
      sharedAt: serializer.fromJson<DateTime?>(json['sharedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'code': serializer.toJson<String>(code),
      'role': serializer.toJson<String>(role),
      'dateKey': serializer.toJson<String>(dateKey),
      'creatorName': serializer.toJson<String>(creatorName),
      'creatorScore': serializer.toJson<int>(creatorScore),
      'myScore': serializer.toJson<int?>(myScore),
      'expiresAt': serializer.toJson<DateTime>(expiresAt),
      'addedAt': serializer.toJson<DateTime>(addedAt),
      'sharedAt': serializer.toJson<DateTime?>(sharedAt),
    };
  }

  VerifiedChallengeRow copyWith({
    String? code,
    String? role,
    String? dateKey,
    String? creatorName,
    int? creatorScore,
    Value<int?> myScore = const Value.absent(),
    DateTime? expiresAt,
    DateTime? addedAt,
    Value<DateTime?> sharedAt = const Value.absent(),
  }) => VerifiedChallengeRow(
    code: code ?? this.code,
    role: role ?? this.role,
    dateKey: dateKey ?? this.dateKey,
    creatorName: creatorName ?? this.creatorName,
    creatorScore: creatorScore ?? this.creatorScore,
    myScore: myScore.present ? myScore.value : this.myScore,
    expiresAt: expiresAt ?? this.expiresAt,
    addedAt: addedAt ?? this.addedAt,
    sharedAt: sharedAt.present ? sharedAt.value : this.sharedAt,
  );
  VerifiedChallengeRow copyWithCompanion(VerifiedChallengesCompanion data) {
    return VerifiedChallengeRow(
      code: data.code.present ? data.code.value : this.code,
      role: data.role.present ? data.role.value : this.role,
      dateKey: data.dateKey.present ? data.dateKey.value : this.dateKey,
      creatorName: data.creatorName.present ? data.creatorName.value : this.creatorName,
      creatorScore: data.creatorScore.present ? data.creatorScore.value : this.creatorScore,
      myScore: data.myScore.present ? data.myScore.value : this.myScore,
      expiresAt: data.expiresAt.present ? data.expiresAt.value : this.expiresAt,
      addedAt: data.addedAt.present ? data.addedAt.value : this.addedAt,
      sharedAt: data.sharedAt.present ? data.sharedAt.value : this.sharedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VerifiedChallengeRow(')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('dateKey: $dateKey, ')
          ..write('creatorName: $creatorName, ')
          ..write('creatorScore: $creatorScore, ')
          ..write('myScore: $myScore, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('sharedAt: $sharedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    code,
    role,
    dateKey,
    creatorName,
    creatorScore,
    myScore,
    expiresAt,
    addedAt,
    sharedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VerifiedChallengeRow &&
          other.code == this.code &&
          other.role == this.role &&
          other.dateKey == this.dateKey &&
          other.creatorName == this.creatorName &&
          other.creatorScore == this.creatorScore &&
          other.myScore == this.myScore &&
          other.expiresAt == this.expiresAt &&
          other.addedAt == this.addedAt &&
          other.sharedAt == this.sharedAt);
}

class VerifiedChallengesCompanion extends UpdateCompanion<VerifiedChallengeRow> {
  final Value<String> code;
  final Value<String> role;
  final Value<String> dateKey;
  final Value<String> creatorName;
  final Value<int> creatorScore;
  final Value<int?> myScore;
  final Value<DateTime> expiresAt;
  final Value<DateTime> addedAt;
  final Value<DateTime?> sharedAt;
  final Value<int> rowid;
  const VerifiedChallengesCompanion({
    this.code = const Value.absent(),
    this.role = const Value.absent(),
    this.dateKey = const Value.absent(),
    this.creatorName = const Value.absent(),
    this.creatorScore = const Value.absent(),
    this.myScore = const Value.absent(),
    this.expiresAt = const Value.absent(),
    this.addedAt = const Value.absent(),
    this.sharedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  VerifiedChallengesCompanion.insert({
    required String code,
    required String role,
    required String dateKey,
    required String creatorName,
    required int creatorScore,
    this.myScore = const Value.absent(),
    required DateTime expiresAt,
    required DateTime addedAt,
    this.sharedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : code = Value(code),
       role = Value(role),
       dateKey = Value(dateKey),
       creatorName = Value(creatorName),
       creatorScore = Value(creatorScore),
       expiresAt = Value(expiresAt),
       addedAt = Value(addedAt);
  static Insertable<VerifiedChallengeRow> custom({
    Expression<String>? code,
    Expression<String>? role,
    Expression<String>? dateKey,
    Expression<String>? creatorName,
    Expression<int>? creatorScore,
    Expression<int>? myScore,
    Expression<DateTime>? expiresAt,
    Expression<DateTime>? addedAt,
    Expression<DateTime>? sharedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (code != null) 'code': code,
      if (role != null) 'role': role,
      if (dateKey != null) 'date_key': dateKey,
      if (creatorName != null) 'creator_name': creatorName,
      if (creatorScore != null) 'creator_score': creatorScore,
      if (myScore != null) 'my_score': myScore,
      if (expiresAt != null) 'expires_at': expiresAt,
      if (addedAt != null) 'added_at': addedAt,
      if (sharedAt != null) 'shared_at': sharedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  VerifiedChallengesCompanion copyWith({
    Value<String>? code,
    Value<String>? role,
    Value<String>? dateKey,
    Value<String>? creatorName,
    Value<int>? creatorScore,
    Value<int?>? myScore,
    Value<DateTime>? expiresAt,
    Value<DateTime>? addedAt,
    Value<DateTime?>? sharedAt,
    Value<int>? rowid,
  }) {
    return VerifiedChallengesCompanion(
      code: code ?? this.code,
      role: role ?? this.role,
      dateKey: dateKey ?? this.dateKey,
      creatorName: creatorName ?? this.creatorName,
      creatorScore: creatorScore ?? this.creatorScore,
      myScore: myScore ?? this.myScore,
      expiresAt: expiresAt ?? this.expiresAt,
      addedAt: addedAt ?? this.addedAt,
      sharedAt: sharedAt ?? this.sharedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (role.present) {
      map['role'] = Variable<String>(role.value);
    }
    if (dateKey.present) {
      map['date_key'] = Variable<String>(dateKey.value);
    }
    if (creatorName.present) {
      map['creator_name'] = Variable<String>(creatorName.value);
    }
    if (creatorScore.present) {
      map['creator_score'] = Variable<int>(creatorScore.value);
    }
    if (myScore.present) {
      map['my_score'] = Variable<int>(myScore.value);
    }
    if (expiresAt.present) {
      map['expires_at'] = Variable<DateTime>(expiresAt.value);
    }
    if (addedAt.present) {
      map['added_at'] = Variable<DateTime>(addedAt.value);
    }
    if (sharedAt.present) {
      map['shared_at'] = Variable<DateTime>(sharedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VerifiedChallengesCompanion(')
          ..write('code: $code, ')
          ..write('role: $role, ')
          ..write('dateKey: $dateKey, ')
          ..write('creatorName: $creatorName, ')
          ..write('creatorScore: $creatorScore, ')
          ..write('myScore: $myScore, ')
          ..write('expiresAt: $expiresAt, ')
          ..write('addedAt: $addedAt, ')
          ..write('sharedAt: $sharedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $AchievementsTable extends Achievements with TableInfo<$AchievementsTable, AchievementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AchievementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _unlockedAtMeta = const VerificationMeta('unlockedAt');
  @override
  late final GeneratedColumn<DateTime> unlockedAt = GeneratedColumn<DateTime>(
    'unlocked_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _syncedAtMeta = const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<DateTime> syncedAt = GeneratedColumn<DateTime>(
    'synced_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [id, unlockedAt, syncedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'achievements';
  @override
  VerificationContext validateIntegrity(
    Insertable<AchievementRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('unlocked_at')) {
      context.handle(
        _unlockedAtMeta,
        unlockedAt.isAcceptableOrUnknown(data['unlocked_at']!, _unlockedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_unlockedAtMeta);
    }
    if (data.containsKey('synced_at')) {
      context.handle(
        _syncedAtMeta,
        syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AchievementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AchievementRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      unlockedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}unlocked_at'],
      )!,
      syncedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}synced_at'],
      ),
    );
  }

  @override
  $AchievementsTable createAlias(String alias) {
    return $AchievementsTable(attachedDatabase, alias);
  }
}

class AchievementRow extends DataClass implements Insertable<AchievementRow> {
  /// Stable id from `Achievement.id`.
  final String id;
  final DateTime unlockedAt;

  /// Set when synced to the server (Phase 3). Null = local only.
  final DateTime? syncedAt;
  const AchievementRow({required this.id, required this.unlockedAt, this.syncedAt});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['unlocked_at'] = Variable<DateTime>(unlockedAt);
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<DateTime>(syncedAt);
    }
    return map;
  }

  AchievementsCompanion toCompanion(bool nullToAbsent) {
    return AchievementsCompanion(
      id: Value(id),
      unlockedAt: Value(unlockedAt),
      syncedAt: syncedAt == null && nullToAbsent ? const Value.absent() : Value(syncedAt),
    );
  }

  factory AchievementRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AchievementRow(
      id: serializer.fromJson<String>(json['id']),
      unlockedAt: serializer.fromJson<DateTime>(json['unlockedAt']),
      syncedAt: serializer.fromJson<DateTime?>(json['syncedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'unlockedAt': serializer.toJson<DateTime>(unlockedAt),
      'syncedAt': serializer.toJson<DateTime?>(syncedAt),
    };
  }

  AchievementRow copyWith({
    String? id,
    DateTime? unlockedAt,
    Value<DateTime?> syncedAt = const Value.absent(),
  }) => AchievementRow(
    id: id ?? this.id,
    unlockedAt: unlockedAt ?? this.unlockedAt,
    syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
  );
  AchievementRow copyWithCompanion(AchievementsCompanion data) {
    return AchievementRow(
      id: data.id.present ? data.id.value : this.id,
      unlockedAt: data.unlockedAt.present ? data.unlockedAt.value : this.unlockedAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AchievementRow(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('syncedAt: $syncedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, unlockedAt, syncedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AchievementRow &&
          other.id == this.id &&
          other.unlockedAt == this.unlockedAt &&
          other.syncedAt == this.syncedAt);
}

class AchievementsCompanion extends UpdateCompanion<AchievementRow> {
  final Value<String> id;
  final Value<DateTime> unlockedAt;
  final Value<DateTime?> syncedAt;
  final Value<int> rowid;
  const AchievementsCompanion({
    this.id = const Value.absent(),
    this.unlockedAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  AchievementsCompanion.insert({
    required String id,
    required DateTime unlockedAt,
    this.syncedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       unlockedAt = Value(unlockedAt);
  static Insertable<AchievementRow> custom({
    Expression<String>? id,
    Expression<DateTime>? unlockedAt,
    Expression<DateTime>? syncedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (unlockedAt != null) 'unlocked_at': unlockedAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  AchievementsCompanion copyWith({
    Value<String>? id,
    Value<DateTime>? unlockedAt,
    Value<DateTime?>? syncedAt,
    Value<int>? rowid,
  }) {
    return AchievementsCompanion(
      id: id ?? this.id,
      unlockedAt: unlockedAt ?? this.unlockedAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (unlockedAt.present) {
      map['unlocked_at'] = Variable<DateTime>(unlockedAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<DateTime>(syncedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AchievementsCompanion(')
          ..write('id: $id, ')
          ..write('unlockedAt: $unlockedAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DailySessionsTable dailySessions = $DailySessionsTable(this);
  late final $PuzzleResultsTable puzzleResults = $PuzzleResultsTable(this);
  late final $CloudDaysTable cloudDays = $CloudDaysTable(this);
  late final $PlaySessionsTable playSessions = $PlaySessionsTable(this);
  late final $PlayResultsTable playResults = $PlayResultsTable(this);
  late final $ChallengesTable challenges = $ChallengesTable(this);
  late final $VerifiedChallengesTable verifiedChallenges = $VerifiedChallengesTable(this);
  late final $AchievementsTable achievements = $AchievementsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    dailySessions,
    puzzleResults,
    cloudDays,
    playSessions,
    playResults,
    challenges,
    verifiedChallenges,
    achievements,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('daily_sessions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('puzzle_results', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName('play_sessions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('play_results', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$DailySessionsTableCreateCompanionBuilder = DailySessionsCompanion Function({
  required String dateKey,
  required String bankVersion,
  required int scoringVersion,
  required String puzzleIds,
  Value<int> currentIndex,
  Value<int> currentElapsedMs,
  required String status,
  Value<String> mode,
  Value<int?> totalScore,
  required DateTime startedAt,
  Value<DateTime?> completedAt,
  Value<String?> attemptId,
  Value<String?> idempotencyKey,
  Value<DateTime?> verifiedAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$DailySessionsTableUpdateCompanionBuilder = DailySessionsCompanion Function({
  Value<String> dateKey,
  Value<String> bankVersion,
  Value<int> scoringVersion,
  Value<String> puzzleIds,
  Value<int> currentIndex,
  Value<int> currentElapsedMs,
  Value<String> status,
  Value<String> mode,
  Value<int?> totalScore,
  Value<DateTime> startedAt,
  Value<DateTime?> completedAt,
  Value<String?> attemptId,
  Value<String?> idempotencyKey,
  Value<DateTime?> verifiedAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

final class $$DailySessionsTableReferences
    extends BaseReferences<_$AppDatabase, $DailySessionsTable, DailySessionRow> {
  $$DailySessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PuzzleResultsTable, List<PuzzleResultRow>> _puzzleResultsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.puzzleResults,
    aliasName: 'daily_sessions__date_key__puzzle_results__date_key',
  );

  $$PuzzleResultsTableProcessedTableManager get puzzleResultsRefs {
    final manager = $$PuzzleResultsTableTableManager(
      $_db,
      $_db.puzzleResults,
    ).filter((f) => f.dateKey.dateKey.sqlEquals($_itemColumn<String>('date_key')!));

    final cache = $_typedResult.readTableOrNull(_puzzleResultsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$DailySessionsTableFilterComposer extends Composer<_$AppDatabase, $DailySessionsTable> {
  $$DailySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scoringVersion =>
      $composableBuilder(column: $table.scoringVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentElapsedMs => $composableBuilder(
    column: $table.currentElapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get attemptId =>
      $composableBuilder(column: $table.attemptId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get verifiedAt =>
      $composableBuilder(column: $table.verifiedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> puzzleResultsRefs(
    Expression<bool> Function($$PuzzleResultsTableFilterComposer f) f,
  ) {
    final $$PuzzleResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dateKey,
      referencedTable: $db.puzzleResults,
      getReferencedColumn: (t) => t.dateKey,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PuzzleResultsTableFilterComposer(
            $db: $db,
            $table: $db.puzzleResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DailySessionsTableOrderingComposer extends Composer<_$AppDatabase, $DailySessionsTable> {
  $$DailySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scoringVersion => $composableBuilder(
    column: $table.scoringVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentElapsedMs => $composableBuilder(
    column: $table.currentElapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get attemptId =>
      $composableBuilder(column: $table.attemptId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get idempotencyKey => $composableBuilder(
    column: $table.idempotencyKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get verifiedAt =>
      $composableBuilder(column: $table.verifiedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => ColumnOrderings(column));
}

class $$DailySessionsTableAnnotationComposer extends Composer<_$AppDatabase, $DailySessionsTable> {
  $$DailySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => column);

  GeneratedColumn<int> get scoringVersion =>
      $composableBuilder(column: $table.scoringVersion, builder: (column) => column);

  GeneratedColumn<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => column);

  GeneratedColumn<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => column);

  GeneratedColumn<int> get currentElapsedMs =>
      $composableBuilder(column: $table.currentElapsedMs, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumn<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => column);

  GeneratedColumn<String> get attemptId =>
      $composableBuilder(column: $table.attemptId, builder: (column) => column);

  GeneratedColumn<String> get idempotencyKey =>
      $composableBuilder(column: $table.idempotencyKey, builder: (column) => column);

  GeneratedColumn<DateTime> get verifiedAt =>
      $composableBuilder(column: $table.verifiedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  Expression<T> puzzleResultsRefs<T extends Object>(
    Expression<T> Function($$PuzzleResultsTableAnnotationComposer a) f,
  ) {
    final $$PuzzleResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dateKey,
      referencedTable: $db.puzzleResults,
      getReferencedColumn: (t) => t.dateKey,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PuzzleResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.puzzleResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$DailySessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DailySessionsTable,
          DailySessionRow,
          $$DailySessionsTableFilterComposer,
          $$DailySessionsTableOrderingComposer,
          $$DailySessionsTableAnnotationComposer,
          $$DailySessionsTableCreateCompanionBuilder,
          $$DailySessionsTableUpdateCompanionBuilder,
          (DailySessionRow, $$DailySessionsTableReferences),
          DailySessionRow,
          PrefetchHooks Function({bool puzzleResultsRefs})
        > {
  $$DailySessionsTableTableManager(_$AppDatabase db, $DailySessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DailySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$DailySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$DailySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<String> bankVersion = const Value.absent(),
                Value<int> scoringVersion = const Value.absent(),
                Value<String> puzzleIds = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<int> currentElapsedMs = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String> mode = const Value.absent(),
                Value<int?> totalScore = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String?> attemptId = const Value.absent(),
                Value<String?> idempotencyKey = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailySessionsCompanion(
                dateKey: dateKey,
                bankVersion: bankVersion,
                scoringVersion: scoringVersion,
                puzzleIds: puzzleIds,
                currentIndex: currentIndex,
                currentElapsedMs: currentElapsedMs,
                status: status,
                mode: mode,
                totalScore: totalScore,
                startedAt: startedAt,
                completedAt: completedAt,
                attemptId: attemptId,
                idempotencyKey: idempotencyKey,
                verifiedAt: verifiedAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                required String bankVersion,
                required int scoringVersion,
                required String puzzleIds,
                Value<int> currentIndex = const Value.absent(),
                Value<int> currentElapsedMs = const Value.absent(),
                required String status,
                Value<String> mode = const Value.absent(),
                Value<int?> totalScore = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> completedAt = const Value.absent(),
                Value<String?> attemptId = const Value.absent(),
                Value<String?> idempotencyKey = const Value.absent(),
                Value<DateTime?> verifiedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => DailySessionsCompanion.insert(
                dateKey: dateKey,
                bankVersion: bankVersion,
                scoringVersion: scoringVersion,
                puzzleIds: puzzleIds,
                currentIndex: currentIndex,
                currentElapsedMs: currentElapsedMs,
                status: status,
                mode: mode,
                totalScore: totalScore,
                startedAt: startedAt,
                completedAt: completedAt,
                attemptId: attemptId,
                idempotencyKey: idempotencyKey,
                verifiedAt: verifiedAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DailySessionsTable, DailySessionRow>(table),
                  $$DailySessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({puzzleResultsRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (puzzleResultsRefs) db.puzzleResults],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (puzzleResultsRefs)
                    await $_getPrefetchedDataByColumns<
                      DailySessionRow,
                      $DailySessionsTable,
                      PuzzleResultRow,
                      $PuzzleResultsTable
                    >(
                      currentTable: table,
                      referencedTable: $$DailySessionsTableReferences._puzzleResultsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$DailySessionsTableReferences(db, table, p0).puzzleResultsRefs,
                      currentColumn: 'date_key',
                      referencedColumn: 'date_key',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$DailySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DailySessionsTable,
      DailySessionRow,
      $$DailySessionsTableFilterComposer,
      $$DailySessionsTableOrderingComposer,
      $$DailySessionsTableAnnotationComposer,
      $$DailySessionsTableCreateCompanionBuilder,
      $$DailySessionsTableUpdateCompanionBuilder,
      (DailySessionRow, $$DailySessionsTableReferences),
      DailySessionRow,
      PrefetchHooks Function({bool puzzleResultsRefs})
    >;
typedef $$PuzzleResultsTableCreateCompanionBuilder = PuzzleResultsCompanion Function({
  required String dateKey,
  required int position,
  required String puzzleId,
  required String category,
  required int cNum,
  required int cDen,
  required int timeMs,
  required bool timedOut,
  required int baseScore,
  required int speedScore,
  Value<String?> answerJson,
  required DateTime answeredAt,
  Value<int> rowid,
});
typedef $$PuzzleResultsTableUpdateCompanionBuilder = PuzzleResultsCompanion Function({
  Value<String> dateKey,
  Value<int> position,
  Value<String> puzzleId,
  Value<String> category,
  Value<int> cNum,
  Value<int> cDen,
  Value<int> timeMs,
  Value<bool> timedOut,
  Value<int> baseScore,
  Value<int> speedScore,
  Value<String?> answerJson,
  Value<DateTime> answeredAt,
  Value<int> rowid,
});

final class $$PuzzleResultsTableReferences
    extends BaseReferences<_$AppDatabase, $PuzzleResultsTable, PuzzleResultRow> {
  $$PuzzleResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $DailySessionsTable _dateKeyTable(_$AppDatabase db) =>
      db.dailySessions.createAlias('puzzle_results__date_key__daily_sessions__date_key');

  $$DailySessionsTableProcessedTableManager get dateKey {
    final $_column = $_itemColumn<String>('date_key')!;

    final manager = $$DailySessionsTableTableManager(
      $_db,
      $_db.dailySessions,
    ).filter((f) => f.dateKey.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_dateKeyTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PuzzleResultsTableFilterComposer extends Composer<_$AppDatabase, $PuzzleResultsTable> {
  $$PuzzleResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnFilters(column));

  $$DailySessionsTableFilterComposer get dateKey {
    final $$DailySessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dateKey,
      referencedTable: $db.dailySessions,
      getReferencedColumn: (t) => t.dateKey,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DailySessionsTableFilterComposer(
            $db: $db,
            $table: $db.dailySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PuzzleResultsTableOrderingComposer extends Composer<_$AppDatabase, $PuzzleResultsTable> {
  $$PuzzleResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnOrderings(column));

  $$DailySessionsTableOrderingComposer get dateKey {
    final $$DailySessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dateKey,
      referencedTable: $db.dailySessions,
      getReferencedColumn: (t) => t.dateKey,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DailySessionsTableOrderingComposer(
            $db: $db,
            $table: $db.dailySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PuzzleResultsTableAnnotationComposer extends Composer<_$AppDatabase, $PuzzleResultsTable> {
  $$PuzzleResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => column);

  GeneratedColumn<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => column);

  GeneratedColumn<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => column);

  GeneratedColumn<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => column);

  GeneratedColumn<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => column);

  GeneratedColumn<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => column);

  GeneratedColumn<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => column);

  GeneratedColumn<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => column);

  $$DailySessionsTableAnnotationComposer get dateKey {
    final $$DailySessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.dateKey,
      referencedTable: $db.dailySessions,
      getReferencedColumn: (t) => t.dateKey,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$DailySessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.dailySessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PuzzleResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PuzzleResultsTable,
          PuzzleResultRow,
          $$PuzzleResultsTableFilterComposer,
          $$PuzzleResultsTableOrderingComposer,
          $$PuzzleResultsTableAnnotationComposer,
          $$PuzzleResultsTableCreateCompanionBuilder,
          $$PuzzleResultsTableUpdateCompanionBuilder,
          (PuzzleResultRow, $$PuzzleResultsTableReferences),
          PuzzleResultRow,
          PrefetchHooks Function({bool dateKey})
        > {
  $$PuzzleResultsTableTableManager(_$AppDatabase db, $PuzzleResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PuzzleResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PuzzleResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PuzzleResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> puzzleId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> cNum = const Value.absent(),
                Value<int> cDen = const Value.absent(),
                Value<int> timeMs = const Value.absent(),
                Value<bool> timedOut = const Value.absent(),
                Value<int> baseScore = const Value.absent(),
                Value<int> speedScore = const Value.absent(),
                Value<String?> answerJson = const Value.absent(),
                Value<DateTime> answeredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PuzzleResultsCompanion(
                dateKey: dateKey,
                position: position,
                puzzleId: puzzleId,
                category: category,
                cNum: cNum,
                cDen: cDen,
                timeMs: timeMs,
                timedOut: timedOut,
                baseScore: baseScore,
                speedScore: speedScore,
                answerJson: answerJson,
                answeredAt: answeredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                required int position,
                required String puzzleId,
                required String category,
                required int cNum,
                required int cDen,
                required int timeMs,
                required bool timedOut,
                required int baseScore,
                required int speedScore,
                Value<String?> answerJson = const Value.absent(),
                required DateTime answeredAt,
                Value<int> rowid = const Value.absent(),
              }) => PuzzleResultsCompanion.insert(
                dateKey: dateKey,
                position: position,
                puzzleId: puzzleId,
                category: category,
                cNum: cNum,
                cDen: cDen,
                timeMs: timeMs,
                timedOut: timedOut,
                baseScore: baseScore,
                speedScore: speedScore,
                answerJson: answerJson,
                answeredAt: answeredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PuzzleResultsTable, PuzzleResultRow>(table),
                  $$PuzzleResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({dateKey = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (dateKey) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.dateKey,
                        referencedTable: $$PuzzleResultsTableReferences._dateKeyTable(db),
                        referencedColumn: $$PuzzleResultsTableReferences._dateKeyTable(db).dateKey,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PuzzleResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PuzzleResultsTable,
      PuzzleResultRow,
      $$PuzzleResultsTableFilterComposer,
      $$PuzzleResultsTableOrderingComposer,
      $$PuzzleResultsTableAnnotationComposer,
      $$PuzzleResultsTableCreateCompanionBuilder,
      $$PuzzleResultsTableUpdateCompanionBuilder,
      (PuzzleResultRow, $$PuzzleResultsTableReferences),
      PuzzleResultRow,
      PrefetchHooks Function({bool dateKey})
    >;
typedef $$CloudDaysTableCreateCompanionBuilder = CloudDaysCompanion Function({
  required String dateKey,
  required int score,
  required int correct,
  required bool verified,
  required DateTime completedAt,
  Value<int> rowid,
});
typedef $$CloudDaysTableUpdateCompanionBuilder = CloudDaysCompanion Function({
  Value<String> dateKey,
  Value<int> score,
  Value<int> correct,
  Value<bool> verified,
  Value<DateTime> completedAt,
  Value<int> rowid,
});

class $$CloudDaysTableFilterComposer extends Composer<_$AppDatabase, $CloudDaysTable> {
  $$CloudDaysTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get correct =>
      $composableBuilder(column: $table.correct, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnFilters(column));
}

class $$CloudDaysTableOrderingComposer extends Composer<_$AppDatabase, $CloudDaysTable> {
  $$CloudDaysTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get correct =>
      $composableBuilder(column: $table.correct, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnOrderings(column));
}

class $$CloudDaysTableAnnotationComposer extends Composer<_$AppDatabase, $CloudDaysTable> {
  $$CloudDaysTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<int> get score =>
      $composableBuilder(column: $table.score, builder: (column) => column);

  GeneratedColumn<int> get correct =>
      $composableBuilder(column: $table.correct, builder: (column) => column);

  GeneratedColumn<bool> get verified =>
      $composableBuilder(column: $table.verified, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => column);
}

class $$CloudDaysTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CloudDaysTable,
          CloudDayRow,
          $$CloudDaysTableFilterComposer,
          $$CloudDaysTableOrderingComposer,
          $$CloudDaysTableAnnotationComposer,
          $$CloudDaysTableCreateCompanionBuilder,
          $$CloudDaysTableUpdateCompanionBuilder,
          (CloudDayRow, BaseReferences<_$AppDatabase, $CloudDaysTable, CloudDayRow>),
          CloudDayRow,
          PrefetchHooks Function()
        > {
  $$CloudDaysTableTableManager(_$AppDatabase db, $CloudDaysTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CloudDaysTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$CloudDaysTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CloudDaysTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> dateKey = const Value.absent(),
                Value<int> score = const Value.absent(),
                Value<int> correct = const Value.absent(),
                Value<bool> verified = const Value.absent(),
                Value<DateTime> completedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => CloudDaysCompanion(
                dateKey: dateKey,
                score: score,
                correct: correct,
                verified: verified,
                completedAt: completedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String dateKey,
                required int score,
                required int correct,
                required bool verified,
                required DateTime completedAt,
                Value<int> rowid = const Value.absent(),
              }) => CloudDaysCompanion.insert(
                dateKey: dateKey,
                score: score,
                correct: correct,
                verified: verified,
                completedAt: completedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CloudDaysTable, CloudDayRow>(table),
                  BaseReferences<_$AppDatabase, $CloudDaysTable, CloudDayRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CloudDaysTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CloudDaysTable,
      CloudDayRow,
      $$CloudDaysTableFilterComposer,
      $$CloudDaysTableOrderingComposer,
      $$CloudDaysTableAnnotationComposer,
      $$CloudDaysTableCreateCompanionBuilder,
      $$CloudDaysTableUpdateCompanionBuilder,
      (CloudDayRow, BaseReferences<_$AppDatabase, $CloudDaysTable, CloudDayRow>),
      CloudDayRow,
      PrefetchHooks Function()
    >;
typedef $$PlaySessionsTableCreateCompanionBuilder = PlaySessionsCompanion Function({
  Value<int> id,
  required String kind,
  Value<String?> category,
  Value<String?> challengeCode,
  required String bankVersion,
  required int scoringVersion,
  required String puzzleIds,
  Value<int> currentIndex,
  Value<int> currentElapsedMs,
  Value<bool> currentHintUsed,
  required String status,
  Value<int?> totalScore,
  required DateTime startedAt,
  Value<DateTime?> completedAt,
});
typedef $$PlaySessionsTableUpdateCompanionBuilder = PlaySessionsCompanion Function({
  Value<int> id,
  Value<String> kind,
  Value<String?> category,
  Value<String?> challengeCode,
  Value<String> bankVersion,
  Value<int> scoringVersion,
  Value<String> puzzleIds,
  Value<int> currentIndex,
  Value<int> currentElapsedMs,
  Value<bool> currentHintUsed,
  Value<String> status,
  Value<int?> totalScore,
  Value<DateTime> startedAt,
  Value<DateTime?> completedAt,
});

final class $$PlaySessionsTableReferences
    extends BaseReferences<_$AppDatabase, $PlaySessionsTable, PlaySessionRow> {
  $$PlaySessionsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static MultiTypedResultKey<$PlayResultsTable, List<PlayResultRow>> _playResultsRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.playResults,
    aliasName: 'play_sessions__id__play_results__session_id',
  );

  $$PlayResultsTableProcessedTableManager get playResultsRefs {
    final manager = $$PlayResultsTableTableManager(
      $_db,
      $_db.playResults,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_playResultsRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }

  static MultiTypedResultKey<$ChallengesTable, List<ChallengeRow>> _challengesRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.challenges,
    aliasName: 'play_sessions__id__challenges__session_id',
  );

  $$ChallengesTableProcessedTableManager get challengesRefs {
    final manager = $$ChallengesTableTableManager(
      $_db,
      $_db.challenges,
    ).filter((f) => f.sessionId.id.sqlEquals($_itemColumn<int>('id')!));

    final cache = $_typedResult.readTableOrNull(_challengesRefsTable($_db));
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: cache));
  }
}

class $$PlaySessionsTableFilterComposer extends Composer<_$AppDatabase, $PlaySessionsTable> {
  $$PlaySessionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get challengeCode =>
      $composableBuilder(column: $table.challengeCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get scoringVersion =>
      $composableBuilder(column: $table.scoringVersion, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get currentElapsedMs => $composableBuilder(
    column: $table.currentElapsedMs,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get currentHintUsed => $composableBuilder(
    column: $table.currentHintUsed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnFilters(column));

  Expression<bool> playResultsRefs(
    Expression<bool> Function($$PlayResultsTableFilterComposer f) f,
  ) {
    final $$PlayResultsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playResults,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlayResultsTableFilterComposer(
            $db: $db,
            $table: $db.playResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> challengesRefs(Expression<bool> Function($$ChallengesTableFilterComposer f) f) {
    final $$ChallengesTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.challenges,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChallengesTableFilterComposer(
            $db: $db,
            $table: $db.challenges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaySessionsTableOrderingComposer extends Composer<_$AppDatabase, $PlaySessionsTable> {
  $$PlaySessionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get challengeCode => $composableBuilder(
    column: $table.challengeCode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get scoringVersion => $composableBuilder(
    column: $table.scoringVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get currentElapsedMs => $composableBuilder(
    column: $table.currentElapsedMs,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get currentHintUsed => $composableBuilder(
    column: $table.currentHintUsed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => ColumnOrderings(column));
}

class $$PlaySessionsTableAnnotationComposer extends Composer<_$AppDatabase, $PlaySessionsTable> {
  $$PlaySessionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get challengeCode =>
      $composableBuilder(column: $table.challengeCode, builder: (column) => column);

  GeneratedColumn<String> get bankVersion =>
      $composableBuilder(column: $table.bankVersion, builder: (column) => column);

  GeneratedColumn<int> get scoringVersion =>
      $composableBuilder(column: $table.scoringVersion, builder: (column) => column);

  GeneratedColumn<String> get puzzleIds =>
      $composableBuilder(column: $table.puzzleIds, builder: (column) => column);

  GeneratedColumn<int> get currentIndex =>
      $composableBuilder(column: $table.currentIndex, builder: (column) => column);

  GeneratedColumn<int> get currentElapsedMs =>
      $composableBuilder(column: $table.currentElapsedMs, builder: (column) => column);

  GeneratedColumn<bool> get currentHintUsed =>
      $composableBuilder(column: $table.currentHintUsed, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<int> get totalScore =>
      $composableBuilder(column: $table.totalScore, builder: (column) => column);

  GeneratedColumn<DateTime> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get completedAt =>
      $composableBuilder(column: $table.completedAt, builder: (column) => column);

  Expression<T> playResultsRefs<T extends Object>(
    Expression<T> Function($$PlayResultsTableAnnotationComposer a) f,
  ) {
    final $$PlayResultsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.playResults,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlayResultsTableAnnotationComposer(
            $db: $db,
            $table: $db.playResults,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> challengesRefs<T extends Object>(
    Expression<T> Function($$ChallengesTableAnnotationComposer a) f,
  ) {
    final $$ChallengesTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.challenges,
      getReferencedColumn: (t) => t.sessionId,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$ChallengesTableAnnotationComposer(
            $db: $db,
            $table: $db.challenges,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$PlaySessionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlaySessionsTable,
          PlaySessionRow,
          $$PlaySessionsTableFilterComposer,
          $$PlaySessionsTableOrderingComposer,
          $$PlaySessionsTableAnnotationComposer,
          $$PlaySessionsTableCreateCompanionBuilder,
          $$PlaySessionsTableUpdateCompanionBuilder,
          (PlaySessionRow, $$PlaySessionsTableReferences),
          PlaySessionRow,
          PrefetchHooks Function({bool playResultsRefs, bool challengesRefs})
        > {
  $$PlaySessionsTableTableManager(_$AppDatabase db, $PlaySessionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlaySessionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlaySessionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlaySessionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                Value<String> kind = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String?> challengeCode = const Value.absent(),
                Value<String> bankVersion = const Value.absent(),
                Value<int> scoringVersion = const Value.absent(),
                Value<String> puzzleIds = const Value.absent(),
                Value<int> currentIndex = const Value.absent(),
                Value<int> currentElapsedMs = const Value.absent(),
                Value<bool> currentHintUsed = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<int?> totalScore = const Value.absent(),
                Value<DateTime> startedAt = const Value.absent(),
                Value<DateTime?> completedAt = const Value.absent(),
              }) => PlaySessionsCompanion(
                id: id,
                kind: kind,
                category: category,
                challengeCode: challengeCode,
                bankVersion: bankVersion,
                scoringVersion: scoringVersion,
                puzzleIds: puzzleIds,
                currentIndex: currentIndex,
                currentElapsedMs: currentElapsedMs,
                currentHintUsed: currentHintUsed,
                status: status,
                totalScore: totalScore,
                startedAt: startedAt,
                completedAt: completedAt,
              ),
          createCompanionCallback:
              ({
                Value<int> id = const Value.absent(),
                required String kind,
                Value<String?> category = const Value.absent(),
                Value<String?> challengeCode = const Value.absent(),
                required String bankVersion,
                required int scoringVersion,
                required String puzzleIds,
                Value<int> currentIndex = const Value.absent(),
                Value<int> currentElapsedMs = const Value.absent(),
                Value<bool> currentHintUsed = const Value.absent(),
                required String status,
                Value<int?> totalScore = const Value.absent(),
                required DateTime startedAt,
                Value<DateTime?> completedAt = const Value.absent(),
              }) => PlaySessionsCompanion.insert(
                id: id,
                kind: kind,
                category: category,
                challengeCode: challengeCode,
                bankVersion: bankVersion,
                scoringVersion: scoringVersion,
                puzzleIds: puzzleIds,
                currentIndex: currentIndex,
                currentElapsedMs: currentElapsedMs,
                currentHintUsed: currentHintUsed,
                status: status,
                totalScore: totalScore,
                startedAt: startedAt,
                completedAt: completedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlaySessionsTable, PlaySessionRow>(table),
                  $$PlaySessionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({playResultsRefs = false, challengesRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (playResultsRefs) db.playResults,
                if (challengesRefs) db.challenges,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (playResultsRefs)
                    await $_getPrefetchedDataByColumns<
                      PlaySessionRow,
                      $PlaySessionsTable,
                      PlayResultRow,
                      $PlayResultsTable
                    >(
                      currentTable: table,
                      referencedTable: $$PlaySessionsTableReferences._playResultsRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PlaySessionsTableReferences(db, table, p0).playResultsRefs,
                      currentColumn: 'id',
                      referencedColumn: 'session_id',
                      typedResults: items,
                    ),
                  if (challengesRefs)
                    await $_getPrefetchedDataByColumns<
                      PlaySessionRow,
                      $PlaySessionsTable,
                      ChallengeRow,
                      $ChallengesTable
                    >(
                      currentTable: table,
                      referencedTable: $$PlaySessionsTableReferences._challengesRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$PlaySessionsTableReferences(db, table, p0).challengesRefs,
                      currentColumn: 'id',
                      referencedColumn: 'session_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$PlaySessionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlaySessionsTable,
      PlaySessionRow,
      $$PlaySessionsTableFilterComposer,
      $$PlaySessionsTableOrderingComposer,
      $$PlaySessionsTableAnnotationComposer,
      $$PlaySessionsTableCreateCompanionBuilder,
      $$PlaySessionsTableUpdateCompanionBuilder,
      (PlaySessionRow, $$PlaySessionsTableReferences),
      PlaySessionRow,
      PrefetchHooks Function({bool playResultsRefs, bool challengesRefs})
    >;
typedef $$PlayResultsTableCreateCompanionBuilder = PlayResultsCompanion Function({
  required int sessionId,
  required int position,
  required String puzzleId,
  required String category,
  required int cNum,
  required int cDen,
  required int timeMs,
  required bool timedOut,
  required int baseScore,
  required int speedScore,
  Value<bool> hintUsed,
  Value<bool> retried,
  required bool firstTryCorrect,
  Value<String?> answerJson,
  required String dayKey,
  required DateTime answeredAt,
  Value<int> rowid,
});
typedef $$PlayResultsTableUpdateCompanionBuilder = PlayResultsCompanion Function({
  Value<int> sessionId,
  Value<int> position,
  Value<String> puzzleId,
  Value<String> category,
  Value<int> cNum,
  Value<int> cDen,
  Value<int> timeMs,
  Value<bool> timedOut,
  Value<int> baseScore,
  Value<int> speedScore,
  Value<bool> hintUsed,
  Value<bool> retried,
  Value<bool> firstTryCorrect,
  Value<String?> answerJson,
  Value<String> dayKey,
  Value<DateTime> answeredAt,
  Value<int> rowid,
});

final class $$PlayResultsTableReferences
    extends BaseReferences<_$AppDatabase, $PlayResultsTable, PlayResultRow> {
  $$PlayResultsTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlaySessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.playSessions.createAlias('play_results__session_id__play_sessions__id');

  $$PlaySessionsTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<int>('session_id')!;

    final manager = $$PlaySessionsTableTableManager(
      $_db,
      $_db.playSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$PlayResultsTableFilterComposer extends Composer<_$AppDatabase, $PlayResultsTable> {
  $$PlayResultsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hintUsed =>
      $composableBuilder(column: $table.hintUsed, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get retried =>
      $composableBuilder(column: $table.retried, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get firstTryCorrect => $composableBuilder(
    column: $table.firstTryCorrect,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnFilters(column));

  $$PlaySessionsTableFilterComposer get sessionId {
    final $$PlaySessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableFilterComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayResultsTableOrderingComposer extends Composer<_$AppDatabase, $PlayResultsTable> {
  $$PlayResultsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hintUsed =>
      $composableBuilder(column: $table.hintUsed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get retried =>
      $composableBuilder(column: $table.retried, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get firstTryCorrect => $composableBuilder(
    column: $table.firstTryCorrect,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => ColumnOrderings(column));

  $$PlaySessionsTableOrderingComposer get sessionId {
    final $$PlaySessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableOrderingComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayResultsTableAnnotationComposer extends Composer<_$AppDatabase, $PlayResultsTable> {
  $$PlayResultsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get puzzleId =>
      $composableBuilder(column: $table.puzzleId, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<int> get cNum =>
      $composableBuilder(column: $table.cNum, builder: (column) => column);

  GeneratedColumn<int> get cDen =>
      $composableBuilder(column: $table.cDen, builder: (column) => column);

  GeneratedColumn<int> get timeMs =>
      $composableBuilder(column: $table.timeMs, builder: (column) => column);

  GeneratedColumn<bool> get timedOut =>
      $composableBuilder(column: $table.timedOut, builder: (column) => column);

  GeneratedColumn<int> get baseScore =>
      $composableBuilder(column: $table.baseScore, builder: (column) => column);

  GeneratedColumn<int> get speedScore =>
      $composableBuilder(column: $table.speedScore, builder: (column) => column);

  GeneratedColumn<bool> get hintUsed =>
      $composableBuilder(column: $table.hintUsed, builder: (column) => column);

  GeneratedColumn<bool> get retried =>
      $composableBuilder(column: $table.retried, builder: (column) => column);

  GeneratedColumn<bool> get firstTryCorrect =>
      $composableBuilder(column: $table.firstTryCorrect, builder: (column) => column);

  GeneratedColumn<String> get answerJson =>
      $composableBuilder(column: $table.answerJson, builder: (column) => column);

  GeneratedColumn<String> get dayKey =>
      $composableBuilder(column: $table.dayKey, builder: (column) => column);

  GeneratedColumn<DateTime> get answeredAt =>
      $composableBuilder(column: $table.answeredAt, builder: (column) => column);

  $$PlaySessionsTableAnnotationComposer get sessionId {
    final $$PlaySessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$PlayResultsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PlayResultsTable,
          PlayResultRow,
          $$PlayResultsTableFilterComposer,
          $$PlayResultsTableOrderingComposer,
          $$PlayResultsTableAnnotationComposer,
          $$PlayResultsTableCreateCompanionBuilder,
          $$PlayResultsTableUpdateCompanionBuilder,
          (PlayResultRow, $$PlayResultsTableReferences),
          PlayResultRow,
          PrefetchHooks Function({bool sessionId})
        > {
  $$PlayResultsTableTableManager(_$AppDatabase db, $PlayResultsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PlayResultsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$PlayResultsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PlayResultsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<int> sessionId = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> puzzleId = const Value.absent(),
                Value<String> category = const Value.absent(),
                Value<int> cNum = const Value.absent(),
                Value<int> cDen = const Value.absent(),
                Value<int> timeMs = const Value.absent(),
                Value<bool> timedOut = const Value.absent(),
                Value<int> baseScore = const Value.absent(),
                Value<int> speedScore = const Value.absent(),
                Value<bool> hintUsed = const Value.absent(),
                Value<bool> retried = const Value.absent(),
                Value<bool> firstTryCorrect = const Value.absent(),
                Value<String?> answerJson = const Value.absent(),
                Value<String> dayKey = const Value.absent(),
                Value<DateTime> answeredAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => PlayResultsCompanion(
                sessionId: sessionId,
                position: position,
                puzzleId: puzzleId,
                category: category,
                cNum: cNum,
                cDen: cDen,
                timeMs: timeMs,
                timedOut: timedOut,
                baseScore: baseScore,
                speedScore: speedScore,
                hintUsed: hintUsed,
                retried: retried,
                firstTryCorrect: firstTryCorrect,
                answerJson: answerJson,
                dayKey: dayKey,
                answeredAt: answeredAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required int sessionId,
                required int position,
                required String puzzleId,
                required String category,
                required int cNum,
                required int cDen,
                required int timeMs,
                required bool timedOut,
                required int baseScore,
                required int speedScore,
                Value<bool> hintUsed = const Value.absent(),
                Value<bool> retried = const Value.absent(),
                required bool firstTryCorrect,
                Value<String?> answerJson = const Value.absent(),
                required String dayKey,
                required DateTime answeredAt,
                Value<int> rowid = const Value.absent(),
              }) => PlayResultsCompanion.insert(
                sessionId: sessionId,
                position: position,
                puzzleId: puzzleId,
                category: category,
                cNum: cNum,
                cDen: cDen,
                timeMs: timeMs,
                timedOut: timedOut,
                baseScore: baseScore,
                speedScore: speedScore,
                hintUsed: hintUsed,
                retried: retried,
                firstTryCorrect: firstTryCorrect,
                answerJson: answerJson,
                dayKey: dayKey,
                answeredAt: answeredAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PlayResultsTable, PlayResultRow>(table),
                  $$PlayResultsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$PlayResultsTableReferences._sessionIdTable(db),
                        referencedColumn: $$PlayResultsTableReferences._sessionIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$PlayResultsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PlayResultsTable,
      PlayResultRow,
      $$PlayResultsTableFilterComposer,
      $$PlayResultsTableOrderingComposer,
      $$PlayResultsTableAnnotationComposer,
      $$PlayResultsTableCreateCompanionBuilder,
      $$PlayResultsTableUpdateCompanionBuilder,
      (PlayResultRow, $$PlayResultsTableReferences),
      PlayResultRow,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$ChallengesTableCreateCompanionBuilder = ChallengesCompanion Function({
  required String code,
  required String role,
  required int bankMajor,
  required int seed,
  Value<int?> claimedScore,
  Value<int?> sessionId,
  required DateTime createdAt,
  Value<DateTime?> sharedAt,
  Value<int> rowid,
});
typedef $$ChallengesTableUpdateCompanionBuilder = ChallengesCompanion Function({
  Value<String> code,
  Value<String> role,
  Value<int> bankMajor,
  Value<int> seed,
  Value<int?> claimedScore,
  Value<int?> sessionId,
  Value<DateTime> createdAt,
  Value<DateTime?> sharedAt,
  Value<int> rowid,
});

final class $$ChallengesTableReferences
    extends BaseReferences<_$AppDatabase, $ChallengesTable, ChallengeRow> {
  $$ChallengesTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $PlaySessionsTable _sessionIdTable(_$AppDatabase db) =>
      db.playSessions.createAlias('challenges__session_id__play_sessions__id');

  $$PlaySessionsTableProcessedTableManager? get sessionId {
    final $_column = $_itemColumn<int>('session_id');
    if ($_column == null) return null;
    final manager = $$PlaySessionsTableTableManager(
      $_db,
      $_db.playSessions,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(manager.$state.copyWith(prefetchedData: [item]));
  }
}

class $$ChallengesTableFilterComposer extends Composer<_$AppDatabase, $ChallengesTable> {
  $$ChallengesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get bankMajor =>
      $composableBuilder(column: $table.bankMajor, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get claimedScore =>
      $composableBuilder(column: $table.claimedScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => ColumnFilters(column));

  $$PlaySessionsTableFilterComposer get sessionId {
    final $$PlaySessionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableFilterComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChallengesTableOrderingComposer extends Composer<_$AppDatabase, $ChallengesTable> {
  $$ChallengesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get bankMajor =>
      $composableBuilder(column: $table.bankMajor, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get claimedScore =>
      $composableBuilder(column: $table.claimedScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => ColumnOrderings(column));

  $$PlaySessionsTableOrderingComposer get sessionId {
    final $$PlaySessionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableOrderingComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChallengesTableAnnotationComposer extends Composer<_$AppDatabase, $ChallengesTable> {
  $$ChallengesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<int> get bankMajor =>
      $composableBuilder(column: $table.bankMajor, builder: (column) => column);

  GeneratedColumn<int> get seed =>
      $composableBuilder(column: $table.seed, builder: (column) => column);

  GeneratedColumn<int> get claimedScore =>
      $composableBuilder(column: $table.claimedScore, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => column);

  $$PlaySessionsTableAnnotationComposer get sessionId {
    final $$PlaySessionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.playSessions,
      getReferencedColumn: (t) => t.id,
      builder: (joinBuilder, {$addJoinBuilderToRootComposer, $removeJoinBuilderFromRootComposer}) =>
          $$PlaySessionsTableAnnotationComposer(
            $db: $db,
            $table: $db.playSessions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ChallengesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ChallengesTable,
          ChallengeRow,
          $$ChallengesTableFilterComposer,
          $$ChallengesTableOrderingComposer,
          $$ChallengesTableAnnotationComposer,
          $$ChallengesTableCreateCompanionBuilder,
          $$ChallengesTableUpdateCompanionBuilder,
          (ChallengeRow, $$ChallengesTableReferences),
          ChallengeRow,
          PrefetchHooks Function({bool sessionId})
        > {
  $$ChallengesTableTableManager(_$AppDatabase db, $ChallengesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ChallengesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ChallengesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ChallengesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> code = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<int> bankMajor = const Value.absent(),
                Value<int> seed = const Value.absent(),
                Value<int?> claimedScore = const Value.absent(),
                Value<int?> sessionId = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime?> sharedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChallengesCompanion(
                code: code,
                role: role,
                bankMajor: bankMajor,
                seed: seed,
                claimedScore: claimedScore,
                sessionId: sessionId,
                createdAt: createdAt,
                sharedAt: sharedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String code,
                required String role,
                required int bankMajor,
                required int seed,
                Value<int?> claimedScore = const Value.absent(),
                Value<int?> sessionId = const Value.absent(),
                required DateTime createdAt,
                Value<DateTime?> sharedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ChallengesCompanion.insert(
                code: code,
                role: role,
                bankMajor: bankMajor,
                seed: seed,
                claimedScore: claimedScore,
                sessionId: sessionId,
                createdAt: createdAt,
                sharedAt: sharedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ChallengesTable, ChallengeRow>(table),
                  $$ChallengesTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$ChallengesTableReferences._sessionIdTable(db),
                        referencedColumn: $$ChallengesTableReferences._sessionIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ChallengesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ChallengesTable,
      ChallengeRow,
      $$ChallengesTableFilterComposer,
      $$ChallengesTableOrderingComposer,
      $$ChallengesTableAnnotationComposer,
      $$ChallengesTableCreateCompanionBuilder,
      $$ChallengesTableUpdateCompanionBuilder,
      (ChallengeRow, $$ChallengesTableReferences),
      ChallengeRow,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$VerifiedChallengesTableCreateCompanionBuilder = VerifiedChallengesCompanion Function({
  required String code,
  required String role,
  required String dateKey,
  required String creatorName,
  required int creatorScore,
  Value<int?> myScore,
  required DateTime expiresAt,
  required DateTime addedAt,
  Value<DateTime?> sharedAt,
  Value<int> rowid,
});
typedef $$VerifiedChallengesTableUpdateCompanionBuilder = VerifiedChallengesCompanion Function({
  Value<String> code,
  Value<String> role,
  Value<String> dateKey,
  Value<String> creatorName,
  Value<int> creatorScore,
  Value<int?> myScore,
  Value<DateTime> expiresAt,
  Value<DateTime> addedAt,
  Value<DateTime?> sharedAt,
  Value<int> rowid,
});

class $$VerifiedChallengesTableFilterComposer
    extends Composer<_$AppDatabase, $VerifiedChallengesTable> {
  $$VerifiedChallengesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get creatorName =>
      $composableBuilder(column: $table.creatorName, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get creatorScore =>
      $composableBuilder(column: $table.creatorScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get myScore =>
      $composableBuilder(column: $table.myScore, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => ColumnFilters(column));
}

class $$VerifiedChallengesTableOrderingComposer
    extends Composer<_$AppDatabase, $VerifiedChallengesTable> {
  $$VerifiedChallengesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get creatorName =>
      $composableBuilder(column: $table.creatorName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get creatorScore =>
      $composableBuilder(column: $table.creatorScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get myScore =>
      $composableBuilder(column: $table.myScore, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => ColumnOrderings(column));
}

class $$VerifiedChallengesTableAnnotationComposer
    extends Composer<_$AppDatabase, $VerifiedChallengesTable> {
  $$VerifiedChallengesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get role =>
      $composableBuilder(column: $table.role, builder: (column) => column);

  GeneratedColumn<String> get dateKey =>
      $composableBuilder(column: $table.dateKey, builder: (column) => column);

  GeneratedColumn<String> get creatorName =>
      $composableBuilder(column: $table.creatorName, builder: (column) => column);

  GeneratedColumn<int> get creatorScore =>
      $composableBuilder(column: $table.creatorScore, builder: (column) => column);

  GeneratedColumn<int> get myScore =>
      $composableBuilder(column: $table.myScore, builder: (column) => column);

  GeneratedColumn<DateTime> get expiresAt =>
      $composableBuilder(column: $table.expiresAt, builder: (column) => column);

  GeneratedColumn<DateTime> get addedAt =>
      $composableBuilder(column: $table.addedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get sharedAt =>
      $composableBuilder(column: $table.sharedAt, builder: (column) => column);
}

class $$VerifiedChallengesTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $VerifiedChallengesTable,
          VerifiedChallengeRow,
          $$VerifiedChallengesTableFilterComposer,
          $$VerifiedChallengesTableOrderingComposer,
          $$VerifiedChallengesTableAnnotationComposer,
          $$VerifiedChallengesTableCreateCompanionBuilder,
          $$VerifiedChallengesTableUpdateCompanionBuilder,
          (
            VerifiedChallengeRow,
            BaseReferences<_$AppDatabase, $VerifiedChallengesTable, VerifiedChallengeRow>,
          ),
          VerifiedChallengeRow,
          PrefetchHooks Function()
        > {
  $$VerifiedChallengesTableTableManager(_$AppDatabase db, $VerifiedChallengesTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VerifiedChallengesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VerifiedChallengesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VerifiedChallengesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> code = const Value.absent(),
                Value<String> role = const Value.absent(),
                Value<String> dateKey = const Value.absent(),
                Value<String> creatorName = const Value.absent(),
                Value<int> creatorScore = const Value.absent(),
                Value<int?> myScore = const Value.absent(),
                Value<DateTime> expiresAt = const Value.absent(),
                Value<DateTime> addedAt = const Value.absent(),
                Value<DateTime?> sharedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VerifiedChallengesCompanion(
                code: code,
                role: role,
                dateKey: dateKey,
                creatorName: creatorName,
                creatorScore: creatorScore,
                myScore: myScore,
                expiresAt: expiresAt,
                addedAt: addedAt,
                sharedAt: sharedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String code,
                required String role,
                required String dateKey,
                required String creatorName,
                required int creatorScore,
                Value<int?> myScore = const Value.absent(),
                required DateTime expiresAt,
                required DateTime addedAt,
                Value<DateTime?> sharedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => VerifiedChallengesCompanion.insert(
                code: code,
                role: role,
                dateKey: dateKey,
                creatorName: creatorName,
                creatorScore: creatorScore,
                myScore: myScore,
                expiresAt: expiresAt,
                addedAt: addedAt,
                sharedAt: sharedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$VerifiedChallengesTable, VerifiedChallengeRow>(table),
                  BaseReferences<_$AppDatabase, $VerifiedChallengesTable, VerifiedChallengeRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$VerifiedChallengesTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $VerifiedChallengesTable,
      VerifiedChallengeRow,
      $$VerifiedChallengesTableFilterComposer,
      $$VerifiedChallengesTableOrderingComposer,
      $$VerifiedChallengesTableAnnotationComposer,
      $$VerifiedChallengesTableCreateCompanionBuilder,
      $$VerifiedChallengesTableUpdateCompanionBuilder,
      (
        VerifiedChallengeRow,
        BaseReferences<_$AppDatabase, $VerifiedChallengesTable, VerifiedChallengeRow>,
      ),
      VerifiedChallengeRow,
      PrefetchHooks Function()
    >;
typedef $$AchievementsTableCreateCompanionBuilder = AchievementsCompanion Function({
  required String id,
  required DateTime unlockedAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});
typedef $$AchievementsTableUpdateCompanionBuilder = AchievementsCompanion Function({
  Value<String> id,
  Value<DateTime> unlockedAt,
  Value<DateTime?> syncedAt,
  Value<int> rowid,
});

class $$AchievementsTableFilterComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => ColumnFilters(column));
}

class $$AchievementsTableOrderingComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => ColumnOrderings(column));
}

class $$AchievementsTableAnnotationComposer extends Composer<_$AppDatabase, $AchievementsTable> {
  $$AchievementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<DateTime> get unlockedAt =>
      $composableBuilder(column: $table.unlockedAt, builder: (column) => column);

  GeneratedColumn<DateTime> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);
}

class $$AchievementsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AchievementsTable,
          AchievementRow,
          $$AchievementsTableFilterComposer,
          $$AchievementsTableOrderingComposer,
          $$AchievementsTableAnnotationComposer,
          $$AchievementsTableCreateCompanionBuilder,
          $$AchievementsTableUpdateCompanionBuilder,
          (AchievementRow, BaseReferences<_$AppDatabase, $AchievementsTable, AchievementRow>),
          AchievementRow,
          PrefetchHooks Function()
        > {
  $$AchievementsTableTableManager(_$AppDatabase db, $AchievementsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AchievementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AchievementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$AchievementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<DateTime> unlockedAt = const Value.absent(),
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchievementsCompanion(
                id: id,
                unlockedAt: unlockedAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required DateTime unlockedAt,
                Value<DateTime?> syncedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => AchievementsCompanion.insert(
                id: id,
                unlockedAt: unlockedAt,
                syncedAt: syncedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AchievementsTable, AchievementRow>(table),
                  BaseReferences<_$AppDatabase, $AchievementsTable, AchievementRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AchievementsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AchievementsTable,
      AchievementRow,
      $$AchievementsTableFilterComposer,
      $$AchievementsTableOrderingComposer,
      $$AchievementsTableAnnotationComposer,
      $$AchievementsTableCreateCompanionBuilder,
      $$AchievementsTableUpdateCompanionBuilder,
      (AchievementRow, BaseReferences<_$AppDatabase, $AchievementsTable, AchievementRow>),
      AchievementRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DailySessionsTableTableManager get dailySessions =>
      $$DailySessionsTableTableManager(_db, _db.dailySessions);
  $$PuzzleResultsTableTableManager get puzzleResults =>
      $$PuzzleResultsTableTableManager(_db, _db.puzzleResults);
  $$CloudDaysTableTableManager get cloudDays => $$CloudDaysTableTableManager(_db, _db.cloudDays);
  $$PlaySessionsTableTableManager get playSessions =>
      $$PlaySessionsTableTableManager(_db, _db.playSessions);
  $$PlayResultsTableTableManager get playResults =>
      $$PlayResultsTableTableManager(_db, _db.playResults);
  $$ChallengesTableTableManager get challenges =>
      $$ChallengesTableTableManager(_db, _db.challenges);
  $$VerifiedChallengesTableTableManager get verifiedChallenges =>
      $$VerifiedChallengesTableTableManager(_db, _db.verifiedChallenges);
  $$AchievementsTableTableManager get achievements =>
      $$AchievementsTableTableManager(_db, _db.achievements);
}
