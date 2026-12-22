import 'dart:convert';
import 'dart:io';

import 'package:brain_battle/core/date_keys.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/services/backend/backend.dart';
import 'package:clock/clock.dart';

/// The fake competitive puzzles the functions' own tests use.
final List<Puzzle> testPool = [
  for (final p
      in (jsonDecode(
            File('../firebase/functions/testdata/competitive_pool.test.json').readAsStringSync(),
          ) as Map)['puzzles']
          as List)
    Puzzle.fromJson(Map<String, Object?>.from(p as Map)),
];

/// An in-memory server with the behaviour the app relies on. The real one is
/// tested in firebase/functions/test; this only has to answer like it.
class FakeBackend implements Backend {
  FakeBackend();

  /// The day's five puzzles, with answers (which [call] never returns).
  final List<Puzzle> puzzles = [
    for (final c in dailyCategoryOrder) testPool.firstWhere((p) => p.category == c),
  ];

  bool offline = false;

  /// Functions whose next reply gets lost after the server did the work.
  final List<String> loseReplyOf = [];

  /// Next failure per function.
  final Map<String, List<String>> failWith = {};
  final List<({String name, Map<String, Object?> data})> calls = [];

  BackendUser? user;
  int _guests = 0;

  /// Uid of an account the chosen Google login already belongs to.
  String? existingGoogleUid;
  bool cancelGoogle = false;

  final Map<String, Map<String, Object?>> attempts = {};
  final Map<String, Map<String, Object?>> challenges = {};
  final Map<String, Map<String, Map<String, Object?>>> progress = {};
  final Map<String, Map<String, int>> achievements = {};
  final Map<String, String> names = {};
  final Set<String> deleted = {};

  /// The server's date if it differs from the phone's: later days stay out.
  String? serverToday;

  /// Other players on every board, best first.
  List<LeaderboardEntry> others = [];

  int countOf(String name) => calls.where((c) => c.name == name).length;

  void _online() {
    if (offline) throw const BackendException(BackendException.offline);
  }

  Future<void> _wire() async {
    await Future<void>.delayed(const Duration(milliseconds: 20));
    _online();
  }

  @override
  bool get isConfigured => true;

  @override
  Future<BackendUser?> currentUser() async => user;

  @override
  Future<BackendUser> ensureSignedIn() async {
    if (user != null) return user!;
    await _wire();
    return user = BackendUser(uid: 'guest${++_guests}', isGuest: true);
  }

  @override
  Future<BackendUser> signInWithGoogle() async {
    await _wire();
    if (cancelGoogle) throw const BackendException(BackendException.cancelled);
    if (existingGoogleUid != null) {
      if (user != null) throw const BackendException(BackendException.googleInUse);
      return user = BackendUser(uid: existingGoogleUid!, isGuest: false);
    }
    return user = BackendUser(uid: user?.uid ?? 'google1', isGuest: false);
  }

  @override
  Future<BackendUser> switchToGoogle() async {
    await _wire();
    return user = BackendUser(uid: existingGoogleUid!, isGuest: false);
  }

  @override
  Future<void> signOut() async => user = null;

  @override
  Future<Map<String, Object?>> call(String name, [Map<String, Object?> data = const {}]) async {
    await _wire();
    // Everything crosses the wire as JSON, like the real thing.
    final d = Map<String, Object?>.from(jsonDecode(jsonEncode(data)) as Map);
    calls.add((name: name, data: d));
    if (user == null) throw const BackendException('signed-out');
    if (deleted.contains(user!.uid)) throw const BackendException('account-deleted');
    if (failWith[name]?.isNotEmpty ?? false) throw BackendException(failWith[name]!.removeAt(0));
    final reply = switch (name) {
      'startAttempt' => _startAttempt(d),
      'markPuzzleStart' => _markPuzzleStart(d),
      'submitAnswer' => _submitAnswer(d),
      'submitAttempt' => _submitAttempt(d),
      'getMyRank' => _myRank(d),
      'updateProfile' => _profile(d),
      'syncProgress' => _sync(d),
      'createFriendChallenge' => _createChallenge(d),
      'getFriendChallenge' => _getChallenge(d),
      'deleteAccount' => _delete(),
      _ => throw StateError(name),
    };
    if (loseReplyOf.remove(name)) throw const BackendException(BackendException.offline);
    return Map<String, Object?>.from(jsonDecode(jsonEncode(reply)) as Map);
  }

  Map<String, Object?> _view(String id) {
    final a = attempts[id]!;
    final outcomes = a['outcomes']! as List<Map<String, Object?>>;
    return {
      'attemptId': id,
      'kind': a['kind'],
      'dateKey': a['dateKey'],
      'challengeCode': null,
      'status': a['final'] == true ? 'final' : 'started',
      'closed': false,
      'puzzleIds': [for (final p in puzzles) p.id],
      'bankVersion': 'test-1',
      'scoringVersion': 1,
      'serverNow': clock.now().millisecondsSinceEpoch,
      'closesAt': 0,
      'opened': (a['starts']! as List).length,
      'outcomes': outcomes,
      'score': a['final'] == true ? _score(outcomes) : null,
      'accuracy': null,
      'totalTimeMs': null,
    };
  }

  static int _score(List<Map<String, Object?>> o) =>
      o.fold(0, (s, x) => s + (x['base']! as int) + (x['speed']! as int));

  Map<String, Object?> _startAttempt(Map<String, Object?> d) {
    final code = d['challengeCode'] as String?;
    final today = dateKeyFor(clock.now());
    final date = code == null ? d['dateKey']! as String : challenges[code]!['dateKey']! as String;
    final id = code == null ? '${user!.uid}_$date' : '${user!.uid}_f_$code';
    if (!attempts.containsKey(id)) {
      if (code == null && date != today) throw const BackendException('wrong-day');
      attempts[id] = {
        'uid': user!.uid,
        'kind': code == null ? 'daily' : 'friend',
        'dateKey': date,
        'code': code,
        'starts': <DateTime>[],
        'outcomes': <Map<String, Object?>>[],
        'final': false,
        'key': null,
      };
    }
    return _view(id);
  }

  Map<String, Object?> _attempt(Object? id) =>
      attempts[id] ?? (throw const BackendException('attempt-not-found'));

  Map<String, Object?> _markPuzzleStart(Map<String, Object?> d) {
    final a = _attempt(d['attemptId']);
    final i = d['index']! as int;
    final starts = a['starts']! as List<DateTime>;
    if (i != (a['outcomes']! as List).length) throw const BackendException('wrong-index');
    if (starts.length == i) starts.add(clock.now());
    final json = puzzles[i].toJson()
      ..remove('accepted')
      ..remove('explanation');
    return {
      'index': i,
      'puzzle': json,
      'elapsedMs': clock.now().difference(starts[i]).inMilliseconds,
    };
  }

  static int displayMs(Puzzle p) => switch (p.content) {
    MemoryGridContent(:final displayMs) => displayMs,
    MemorySequenceContent(:final displayMs) => displayMs,
    _ => 0,
  };

  Map<String, Object?> _submitAnswer(Map<String, Object?> d) {
    final a = _attempt(d['attemptId']);
    final i = d['index']! as int;
    final outcomes = a['outcomes']! as List<Map<String, Object?>>;
    if (i < outcomes.length) return {'index': i, 'outcome': outcomes[i]};
    final p = puzzles[i];
    final elapsed = clock.now().difference((a['starts']! as List<DateTime>)[i]).inMilliseconds;
    final floor = elapsed - displayMs(p) - 3000;
    final client = d['clientMs']! as int;
    final answer = d['answer'] == null
        ? null
        : PlayerAnswer.fromJson(Map<String, Object?>.from(d['answer']! as Map));
    final o = evaluatePuzzle(
      puzzle: p,
      answer: answer,
      answerTimeMs: client < floor ? floor : client,
      timedOut: answer == null,
    );
    outcomes.add({
      'puzzleId': o.puzzleId,
      'category': o.category.id,
      'cNum': o.cNum,
      'cDen': o.cDen,
      'timeMs': o.timeMs,
      'timedOut': o.timedOut,
      'base': o.score.base,
      'speed': o.score.speed,
    });
    return {'index': i, 'outcome': outcomes[i]};
  }

  Map<String, Object?> _submitAttempt(Map<String, Object?> d) {
    final a = _attempt(d['attemptId']);
    if ((a['outcomes']! as List).length < 5) throw const BackendException('incomplete');
    if (a['final'] == true && a['key'] != d['idempotencyKey']) {
      throw const BackendException('already-submitted');
    }
    a['final'] = true;
    a['key'] = d['idempotencyKey'];
    return {..._view(d['attemptId']! as String), 'rank': 1};
  }

  LeaderboardEntry? get _mine {
    final a = attempts['${user?.uid}_${dateKeyFor(clock.now())}'];
    if (a == null || a['final'] != true) return null;
    final o = a['outcomes']! as List<Map<String, Object?>>;
    return LeaderboardEntry(
      uid: user!.uid,
      displayName: names[user!.uid] ?? 'Swift Owl 42',
      avatarId: 'owl',
      score: _score(o),
      totalTimeMs: o.fold(0, (s, x) => s + (x['timeMs']! as int)),
    );
  }

  List<LeaderboardEntry> get board => [...others, ?_mine]
    ..sort(
      (a, b) =>
          a.score != b.score ? b.score.compareTo(a.score) : a.totalTimeMs.compareTo(b.totalTimeMs),
    );

  Map<String, Object?> _myRank(Map<String, Object?> d) {
    final mine = _mine;
    final today = dateKeyFor(clock.now());
    return {
      'board': d['period'] == 'daily' ? 'daily_$today' : 'weekly_${isoWeekKey(today)}',
      'entry': mine == null
          ? null
          : {
              'rank': board.indexWhere((e) => e.uid == mine.uid) + 1,
              'displayName': mine.displayName,
              'avatarId': mine.avatarId,
              'score': mine.score,
              'totalTimeMs': mine.totalTimeMs,
            },
    };
  }

  final List<({String board, int limit, Object? after})> pages = [];

  @override
  Future<LeaderboardPage> leaderboard(String board, {required int limit, Object? after}) async {
    await _wire();
    if (failWith['leaderboard']?.isNotEmpty ?? false) {
      throw BackendException(failWith['leaderboard']!.removeAt(0));
    }
    pages.add((board: board, limit: limit, after: after));
    final from = after as int? ?? 0;
    final all = this.board;
    final page = all.skip(from).take(limit).toList();
    return LeaderboardPage(entries: page, next: page.length < limit ? null : from + limit);
  }

  Map<String, Object?> _profile(Map<String, Object?> d) {
    if (d['displayName'] == 'bad word') throw const BackendException('name-blocked');
    if (d['displayName'] != null) names[user!.uid] = d['displayName']! as String;
    return {'displayName': names[user!.uid] ?? 'Swift Owl 42', 'avatarId': d['avatarId'] ?? 'owl'};
  }

  Map<String, Object?> _sync(Map<String, Object?> d) {
    if (user!.isGuest) throw const BackendException('guest-account');
    final days = progress.putIfAbsent(user!.uid, () => {});
    for (final raw in d['days']! as List) {
      final day = Map<String, Object?>.from(raw as Map);
      final key = day['dateKey']! as String;
      if (serverToday != null && key.compareTo(serverToday!) > 0) continue;
      day['verified'] = attempts['${user!.uid}_$key']?['final'] == true;
      final have = days[key];
      if (have == null || (day['verified'] == true && have['verified'] != true)) days[key] = day;
    }
    final mine = achievements.putIfAbsent(user!.uid, () => {});
    for (final e in (d['achievements']! as Map).entries) {
      final at = e.value as int;
      final had = mine[e.key];
      mine[e.key as String] = had == null || at < had ? at : had;
    }
    return {'days': days.values.toList(), 'achievements': mine};
  }

  Map<String, Object?> _createChallenge(Map<String, Object?> d) {
    final a = attempts['${user!.uid}_${d['dateKey']}'];
    if (a?['final'] != true) throw const BackendException('no-verified-result');
    final score = _score(a!['outcomes']! as List<Map<String, Object?>>);
    addChallenge('G7K4QX9M', dateKey: d['dateKey']! as String, score: score, uid: user!.uid);
    return {'code': 'G7K4QX9M', 'expiresAt': 0, 'score': score};
  }

  void addChallenge(
    String code, {
    required String dateKey,
    int score = 700,
    String uid = 'friend',
    String name = 'Clever Fox 7',
  }) => challenges[code] = {
    'uid': uid,
    'dateKey': dateKey,
    'score': score,
    'name': name,
    'expiresAt': clock.now().add(const Duration(days: 7)).millisecondsSinceEpoch,
  };

  Map<String, Object?> _getChallenge(Map<String, Object?> d) {
    final code = d['code']! as String;
    final c = challenges[code] ?? (throw const BackendException('challenge-not-found'));
    final mine = attempts['${user!.uid}_f_$code'] ?? attempts['${user!.uid}_${c['dateKey']}'];
    final done = mine?['final'] == true;
    return {
      'code': code,
      'dateKey': c['dateKey'],
      'creatorName': c['name'],
      'creatorAvatarId': 'fox',
      'creatorScore': c['score'],
      'creatorTimeMs': 60000,
      'expiresAt': c['expiresAt'],
      'expired': false,
      'completions': c['uid'] == user!.uid ? 2 : null,
      'next': c['uid'] == user!.uid
          ? 'own'
          : done
          ? 'done'
          : c['dateKey'] == dateKeyFor(clock.now())
          ? 'daily'
          : 'friend',
      'myScore': done ? _score(mine!['outcomes']! as List<Map<String, Object?>>) : null,
    };
  }

  Map<String, Object?> _delete() {
    final uid = user!.uid;
    deleted.add(uid);
    attempts.removeWhere((_, a) => a['uid'] == uid);
    challenges.removeWhere((_, c) => c['uid'] == uid);
    progress.remove(uid);
    achievements.remove(uid);
    return {'deleted': true};
  }
}
