import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/progress_repository.dart';
import '../../domain/daily_selection.dart' show dailyCategoryOrder;
import '../../domain/grading.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/models/puzzle_content.dart';
import '../../services/backend/backend.dart';
import '../../services/backend/online_models.dart';
import '../account/account_controller.dart';
import '../account/sync_controller.dart';
import '../achievements/achievement_notifier.dart';
import '../home/home_status.dart';
import '../leaderboard/leaderboard_controller.dart';

/// Random source for idempotency keys; tests may override it.
final onlineRandomProvider = Provider<Random>((ref) => Random.secure());

enum OnlinePhase {
  /// Before a puzzle; its content is not on the phone yet.
  intro,

  /// Asking the server to open the puzzle and start its clock.
  opening,
  playing,

  /// The answer is on its way to the server.
  sending,
  feedback,

  /// Asking the server for the final result.
  finishing,
  completed,
}

class OnlinePlayState {
  const OnlinePlayState({
    required this.attempt,
    required this.phase,
    required this.outcomes,
    this.puzzle,
    this.elapsedMs = 0,
    this.paused = false,
    this.answerPhaseStarted = false,
    this.connectionLost = false,
    this.resumed = false,
    this.clockRunning = false,
  });

  final OnlineAttempt attempt;
  final OnlinePhase phase;
  final List<PuzzleOutcome> outcomes;

  /// The open puzzle, without its answer. Null in the intro.
  final Puzzle? puzzle;
  final int elapsedMs;

  /// Hidden because the app is in the background. The server's clock runs on.
  final bool paused;
  final bool answerPhaseStarted;

  /// The current request failed several times; the player can retry it.
  final bool connectionLost;
  final bool resumed;

  /// The current puzzle was opened earlier, so its clock is already running.
  final bool clockRunning;

  int get total => attempt.puzzleIds.length;

  /// Puzzle being played, or just answered during feedback.
  int get index => switch (phase) {
    OnlinePhase.feedback || OnlinePhase.finishing || OnlinePhase.completed => outcomes.length - 1,
    _ => outcomes.length,
  }.clamp(0, total - 1);

  PuzzleCategory get category => puzzle?.category ?? dailyCategoryOrder[index];
  bool get isLast => outcomes.length >= total;

  OnlinePlayState copyWith({
    OnlinePhase? phase,
    List<PuzzleOutcome>? outcomes,
    Puzzle? puzzle,
    int? elapsedMs,
    bool? paused,
    bool? answerPhaseStarted,
    bool? connectionLost,
  }) => OnlinePlayState(
    attempt: attempt,
    phase: phase ?? this.phase,
    outcomes: outcomes ?? this.outcomes,
    puzzle: puzzle ?? this.puzzle,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    paused: paused ?? this.paused,
    answerPhaseStarted: answerPhaseStarted ?? this.answerPhaseStarted,
    connectionLost: connectionLost ?? this.connectionLost,
    resumed: resumed,
    clockRunning: clockRunning,
  );
}

/// Plays a set the server scores (GDD §6.4): today's Daily 5 ([code] null)
/// or the set of a verified friend challenge.
///
/// The server hands out one puzzle at a time, keeps its own clock and grades
/// each answer on arrival. This class never knows the right answer and never
/// sends a score. The clock can't be paused; the time shown here follows it.
class OnlinePlayController extends AsyncNotifier<OnlinePlayState> {
  OnlinePlayController(this.code);

  final String? code;

  static const _tick = Duration(milliseconds: 200);
  static const connectTimeout = Duration(seconds: 15);
  static const _retryDelays = [Duration(seconds: 1), Duration(seconds: 2), Duration(seconds: 4)];

  Timer? _ticker;

  /// When the answer time of the open puzzle began, on the wall clock: it
  /// keeps running while the phone sleeps, like the server's.
  DateTime? _answerFrom;

  /// Time already lost before this phone showed the puzzle.
  int _lateMs = 0;
  ({PlayerAnswer? answer, int clientMs})? _pending;
  late String _idempotencyKey;

  bool get isDaily => code == null;
  ProgressRepository get _repo => ref.read(progressRepositoryProvider);
  AccountController get _account => ref.read(accountProvider.notifier);
  DateTime get _now => clock.now().toUtc();

  @override
  Future<OnlinePlayState> build() async {
    ref.onDispose(_stopTicker);
    _idempotencyKey = _newKey();
    final today = todayKey();
    if (isDaily) {
      final session = await _repo.session(today);
      if ((session != null && !session.isVerified) ||
          (session == null && await _repo.cloudDay(today) != null)) {
        throw const BackendException(BackendException.startedOffline);
      }
    }
    await ref.read(accountProvider.future);
    final reply = await _account
        .call('startAttempt', isDaily ? {'dateKey': today} : {'challengeCode': code})
        .timeout(
          connectTimeout,
          onTimeout: () => throw const BackendException(BackendException.offline),
        );
    final attempt = OnlineAttempt.fromJson(reply);
    if (isDaily) await _store(attempt);

    if (attempt.isFinal) {
      if (isDaily) {
        await _repo.markVerified(attempt.dateKey, score: attempt.score!, nowUtc: _now);
        ref.invalidate(homeStatusProvider);
      }
      return _state(attempt, OnlinePhase.completed);
    }
    if (attempt.closed) throw const BackendException('attempt-closed');
    if (attempt.outcomes.length >= attempt.puzzleIds.length) {
      // Everything is answered; only the final result is missing.
      unawaited(Future.microtask(_finish));
      return _state(attempt, OnlinePhase.finishing);
    }
    return _state(attempt, OnlinePhase.intro);
  }

  OnlinePlayState _state(OnlineAttempt a, OnlinePhase phase) => OnlinePlayState(
    attempt: a,
    phase: phase,
    outcomes: a.outcomes,
    resumed: a.opened > 0,
    clockRunning: a.opened > a.outcomes.length,
  );

  String _newKey() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnopqrstuvwxyz23456789';
    final random = ref.read(onlineRandomProvider);
    return [for (var i = 0; i < 24; i++) chars[random.nextInt(chars.length)]].join();
  }

  /// Mirrors the server's attempt on the phone, so results, streak and
  /// achievements work exactly as after an offline Daily.
  Future<void> _store(OnlineAttempt a) async {
    var session = await _repo.session(a.dateKey);
    if (session != null && session.attemptId != a.id) {
      // Left over from another account.
      await _repo.discardUnfinishedVerified(a.dateKey);
      session = null;
    }
    session ??= await _repo.startVerifiedSession(
      dateKey: a.dateKey,
      attemptId: a.id,
      idempotencyKey: _idempotencyKey,
      bankVersion: a.bankVersion,
      scoringVersion: a.scoringVersion,
      puzzleIds: a.puzzleIds,
      nowUtc: _now,
    );
    _idempotencyKey = session.idempotencyKey ?? _idempotencyKey;
    for (var i = session.outcomes.length; i < a.outcomes.length; i++) {
      await _repo.recordOutcome(
        dateKey: a.dateKey,
        position: i,
        outcome: a.outcomes[i],
        answer: null,
        nowUtc: _now,
      );
    }
    ref.invalidate(homeStatusProvider);
  }

  OnlinePlayState? get _s => state.value;

  void _emit(OnlinePlayState next) {
    if (ref.mounted) state = AsyncData(next);
  }

  /// Runs [request], repeating it a few times while there is no connection.
  /// Every request of a play is safe to repeat. Returns null after showing
  /// the problem to the player.
  Future<Map<String, Object?>?> _request(String name, Map<String, Object?> data) async {
    for (var tries = 0; ; tries++) {
      try {
        final reply = await _account.call(name, data);
        // The player left meanwhile; the server has it and coming back
        // picks it up from there.
        return ref.mounted ? reply : null;
      } on BackendException catch (e) {
        if (!ref.mounted) return null;
        if (e.isOffline && tries < _retryDelays.length) {
          await Future<void>.delayed(_retryDelays[tries]);
          if (!ref.mounted) return null;
          continue;
        }
        if (e.isTemporary) {
          _emit(_s!.copyWith(connectionLost: true));
        } else {
          state = AsyncError(e, StackTrace.current);
        }
        return null;
      }
    }
  }

  /// Repeats whatever failed.
  void retry() {
    final s = _s;
    if (s == null || !s.connectionLost) return;
    _emit(s.copyWith(connectionLost: false));
    switch (s.phase) {
      case OnlinePhase.opening:
        unawaited(_open());
      case OnlinePhase.sending:
        unawaited(_send());
      case OnlinePhase.finishing:
        unawaited(_finish());
      case _:
    }
  }

  void startPuzzle() {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.intro) return;
    _emit(s.copyWith(phase: OnlinePhase.opening));
    unawaited(_open());
  }

  Future<void> _open() async {
    final s = _s!;
    final reply = await _request('markPuzzleStart', {
      'attemptId': s.attempt.id,
      'index': s.outcomes.length,
    });
    if (reply == null) return;
    final Puzzle puzzle;
    try {
      puzzle = Puzzle.fromJson(Map<String, Object?>.from(reply['puzzle']! as Map));
    } on FormatException catch (e, st) {
      // A puzzle type this app version does not know.
      state = AsyncError(e, st);
      return;
    }
    final elapsed = (reply['elapsedMs']! as num).toInt();
    final displayMs = switch (puzzle.content) {
      MemoryGridContent(:final displayMs) => displayMs,
      MemorySequenceContent(:final displayMs) => displayMs,
      _ => 0,
    };
    // A Memory puzzle reopened after its display time must not show its
    // symbols again (D-24).
    final showing = displayMs > 0 && elapsed < displayMs;
    final timed = puzzle.category != PuzzleCategory.reaction && !showing;
    _lateMs = timed ? elapsed - displayMs : elapsed;
    _answerFrom = timed ? _now : null;
    _emit(
      _s!.copyWith(
        phase: OnlinePhase.playing,
        puzzle: puzzle,
        elapsedMs: timed ? _lateMs : 0,
        answerPhaseStarted: timed,
      ),
    );
    _ticker = Timer.periodic(_tick, (_) => _onTick());
  }

  int get _elapsedMs =>
      _answerFrom == null ? 0 : max(0, _now.difference(_answerFrom!).inMilliseconds) + _lateMs;

  /// Called by the Memory view when the symbols are hidden.
  void beginAnswerPhase() {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.playing || s.answerPhaseStarted) return;
    _answerFrom = _now;
    _emit(s.copyWith(answerPhaseStarted: true));
  }

  void _onTick() {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.playing || _answerFrom == null) return;
    final elapsed = _elapsedMs;
    if (elapsed >= s.puzzle!.timeLimitMs) {
      submit(null);
      return;
    }
    if (!s.paused) _emit(s.copyWith(elapsedMs: elapsed));
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// Sends the answer; null = the time ran out.
  void submit(PlayerAnswer? answer) {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.playing) return;
    _stopTicker();
    _pending = (answer: answer, clientMs: _elapsedMs);
    _emit(s.copyWith(phase: OnlinePhase.sending, paused: false));
    unawaited(_send());
  }

  Future<void> _send() async {
    final s = _s!;
    final index = s.outcomes.length;
    final pending = _pending!;
    final reply = await _request('submitAnswer', {
      'attemptId': s.attempt.id,
      'index': index,
      'answer': pending.answer?.toJson(),
      'clientMs': pending.clientMs,
    });
    if (reply == null) return;
    final outcome = outcomeFromJson(Map<String, Object?>.from(reply['outcome']! as Map));
    if (isDaily) {
      await _repo.recordOutcome(
        dateKey: s.attempt.dateKey,
        position: index,
        outcome: outcome,
        answer: pending.answer,
        nowUtc: _now,
      );
    }
    if (!ref.mounted) return;
    if (isDaily) ref.invalidate(homeStatusProvider);
    _pending = null;
    _emit(_s!.copyWith(phase: OnlinePhase.feedback, outcomes: [..._s!.outcomes, outcome]));
  }

  /// Feedback → next puzzle, or the final result.
  void next() {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.feedback) return;
    if (s.isLast) {
      _emit(s.copyWith(phase: OnlinePhase.finishing));
      unawaited(_finish());
      return;
    }
    _answerFrom = null;
    _emit(OnlinePlayState(attempt: s.attempt, phase: OnlinePhase.intro, outcomes: s.outcomes));
  }

  Future<void> _finish() async {
    if (!ref.mounted) return;
    final s = _s ?? await future;
    final repo = _repo;
    if (isDaily) {
      // The Daily is complete on this phone already. If the connection drops
      // here, the sync confirms it later with the same key.
      try {
        final reply = await _account.call('submitAttempt', {
          'attemptId': s.attempt.id,
          'idempotencyKey': _idempotencyKey,
        });
        await repo.markVerified(
          s.attempt.dateKey,
          score: OnlineAttempt.fromJson(reply).score!,
          nowUtc: _now,
        );
      } on BackendException {
        // Left for SyncController; the results screen shows "Verifying…".
      }
    } else {
      final reply = await _request('submitAttempt', {
        'attemptId': s.attempt.id,
        'idempotencyKey': _idempotencyKey,
      });
      if (reply == null) return;
    }
    if (!ref.mounted) return;
    if (isDaily) {
      try {
        await ref.read(achievementNotifierProvider.notifier).check();
      } on Object {
        // Achievements never block finishing; retried at the next check.
      }
      if (!ref.mounted) return;
      ref
        ..invalidate(homeStatusProvider)
        ..invalidate(leaderboardProvider);
      unawaited(ref.read(syncProvider.notifier).sync());
    }
    _emit(s.copyWith(phase: OnlinePhase.completed));
  }

  /// Hides the puzzle while the app is in the background. The server's clock
  /// can't be stopped, so neither is this one.
  void hide() {
    final s = _s;
    if (s == null || s.phase != OnlinePhase.playing || s.paused) return;
    _emit(s.copyWith(paused: true));
  }

  void show() {
    final s = _s;
    if (s == null || !s.paused) return;
    _emit(s.copyWith(paused: false, elapsedMs: _elapsedMs));
  }

  /// Gives up the online Daily so today can still be played offline (not
  /// ranked). Only before it is finished.
  Future<void> switchToOffline() async {
    _stopTicker();
    await _repo.discardUnfinishedVerified(todayKey());
    if (ref.mounted) ref.invalidate(homeStatusProvider);
  }
}

final onlinePlayProvider = AsyncNotifierProvider.autoDispose
    .family<OnlinePlayController, OnlinePlayState, String?>(
      OnlinePlayController.new,
      retry: (_, _) => null,
    );
