import 'puzzle_category.dart';
import 'puzzle_content.dart';

/// One puzzle record from the bundled bank (GDD §3, schema version 1).
class Puzzle {
  const Puzzle({
    required this.id,
    required this.category,
    required this.pool,
    required this.difficulty,
    required this.locale,
    required this.status,
    required this.prompt,
    required this.content,
    required this.answerFormat,
    required this.options,
    required this.accepted,
    required this.explanation,
    required this.timeLimitMs,
    required this.parMs,
    required this.rev,
    this.sinceMajor = 1,
  });

  final String id;
  final PuzzleCategory category;
  final PuzzlePool pool;
  final int difficulty;
  final String locale;
  final PuzzleStatus status;
  final String prompt;
  final PuzzleContent content;
  final AnswerFormat answerFormat;
  final List<String> options;
  final List<String> accepted;
  final String explanation;
  final int timeLimitMs;
  final int parMs;
  final int rev;

  /// Practice pool only: the practice bank major version that added this
  /// puzzle. Offline challenge codes for major M draw only from puzzles with
  /// `sinceMajor <= M`, so older codes keep working after content grows.
  final int sinceMajor;

  /// Parses one record. Throws [FormatException] for unknown enum values or
  /// missing fields; content-level rules are checked by `PuzzleValidator`.
  static Puzzle fromJson(Map<String, Object?> json) {
    T req<T>(String key) {
      final v = json[key];
      if (v is! T) {
        throw FormatException('Puzzle ${json['id']}: field "$key" missing or wrong type');
      }
      return v;
    }

    final category = PuzzleCategory.tryParse(json['category'] as String?);
    final pool = PuzzlePool.tryParse(json['pool'] as String?);
    final status = PuzzleStatus.tryParse(json['status'] as String?);
    final format = AnswerFormat.tryParse(json['answerFormat'] as String?);
    final id = req<String>('id');
    if (category == null) throw FormatException('$id: unknown category', json['category']);
    if (pool == null) throw FormatException('$id: unknown pool', json['pool']);
    if (status == null) throw FormatException('$id: unknown status', json['status']);
    if (format == null) throw FormatException('$id: unknown answerFormat', json['answerFormat']);

    return Puzzle(
      id: id,
      category: category,
      pool: pool,
      difficulty: req<int>('difficulty'),
      locale: (json['locale'] as String?) ?? 'en',
      status: status,
      prompt: req<String>('prompt'),
      content: PuzzleContent.fromJson(
        Map<String, Object?>.from(req<Map<Object?, Object?>>('content')),
      ),
      answerFormat: format,
      options: List<String>.from((json['options'] as List?) ?? const []),
      accepted: List<String>.from((json['accepted'] as List?) ?? const []),
      explanation: (json['explanation'] as String?) ?? '',
      timeLimitMs: req<int>('timeLimitMs'),
      parMs: req<int>('parMs'),
      rev: (json['rev'] as int?) ?? 1,
      sinceMajor: (json['sinceMajor'] as int?) ?? 1,
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'category': category.id,
    'pool': pool.id,
    'difficulty': difficulty,
    'locale': locale,
    'status': status.id,
    'prompt': prompt,
    'content': content.toJson(),
    'answerFormat': answerFormat.id,
    'options': options,
    'accepted': accepted,
    'explanation': explanation,
    'timeLimitMs': timeLimitMs,
    'parMs': parMs,
    'rev': rev,
    if (sinceMajor != 1) 'sinceMajor': sinceMajor,
  };
}

/// The whole bundled bank.
class PuzzleBank {
  PuzzleBank({
    required this.schemaVersion,
    required this.bankVersion,
    required List<Puzzle> puzzles,
    this.majorVersion = 1,
  }) : puzzles = List.unmodifiable(puzzles),
       _byId = {for (final p in puzzles) p.id: p};

  static const supportedSchemaVersion = 1;

  final int schemaVersion;
  final String bankVersion;

  /// Practice bank major version (GDD §8.1, 10 bits in a challenge code).
  /// Daily banks leave it at 1.
  final int majorVersion;
  final List<Puzzle> puzzles;
  final Map<String, Puzzle> _byId;

  Puzzle? byId(String id) => _byId[id];

  /// Approved puzzles of [category] in [pool].
  List<Puzzle> playable(PuzzleCategory category, PuzzlePool pool) => [
    for (final p in puzzles)
      if (p.category == category && p.pool == pool && p.status == PuzzleStatus.approved) p,
  ];

  static PuzzleBank fromJson(Map<String, Object?> json) {
    final schema = json['schemaVersion'];
    if (schema != supportedSchemaVersion) {
      throw FormatException('Unsupported bank schemaVersion', schema);
    }
    final version = json['bankVersion'];
    if (version is! String || version.isEmpty) {
      throw const FormatException('Missing bankVersion');
    }
    final list = json['puzzles'];
    if (list is! List) throw const FormatException('Missing puzzles list');
    final major = json['majorVersion'] ?? 1;
    if (major is! int || major < 1 || major > 1023) {
      throw FormatException('majorVersion must be 1–1023', major);
    }
    return PuzzleBank(
      schemaVersion: schema as int,
      bankVersion: version,
      majorVersion: major,
      puzzles: [for (final p in list) Puzzle.fromJson(Map<String, Object?>.from(p as Map))],
    );
  }

  Map<String, Object?> toJson() => {
    'schemaVersion': schemaVersion,
    'bankVersion': bankVersion,
    if (majorVersion != 1) 'majorVersion': majorVersion,
    'puzzles': [for (final p in puzzles) p.toJson()],
  };
}
