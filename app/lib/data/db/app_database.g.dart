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

  /// `local` (offline). Phase 3 adds `verified`.
  final String mode;
  final int? totalScore;
  final DateTime startedAt;
  final DateTime? completedAt;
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
          ..write('completedAt: $completedAt')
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
          other.completedAt == this.completedAt);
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

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $DailySessionsTable dailySessions = $DailySessionsTable(this);
  late final $PuzzleResultsTable puzzleResults = $PuzzleResultsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [dailySessions, puzzleResults];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName('daily_sessions', limitUpdateKind: UpdateKind.delete),
      result: [TableUpdate('puzzle_results', kind: UpdateKind.delete)],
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

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$DailySessionsTableTableManager get dailySessions =>
      $$DailySessionsTableTableManager(_db, _db.dailySessions);
  $$PuzzleResultsTableTableManager get puzzleResults =>
      $$PuzzleResultsTableTableManager(_db, _db.puzzleResults);
}
