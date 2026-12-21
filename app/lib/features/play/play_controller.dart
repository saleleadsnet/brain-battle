import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/play_repository.dart';
import '../../domain/grading.dart';
import '../../domain/hints.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/puzzle_timer.dart';
import '../achievements/achievement_notifier.dart';
import '../daily/daily_controller.dart' show DailyPhase;

/// A Practice session or friend-challenge play in progress.
class PlayState {
  const PlayState({
    required this.playId,
    required this.kind,
    required this.puzzles,
    required this.index,
    required this.phase,
    required this.outcomes,
    this.paused = false,
    this.elapsedMs = 0,
    this.answerPhaseStarted = false,
    this.lastAnswer,
    this.lastAttempt,
    this.hint,
    this.retrying = false,
    this.attempt = 0,
  });

  final int playId;
  final PlayKind kind;
  final List<Puzzle> puzzles;
  final int index;
  final DailyPhase phase;

  /// Stored result per answered position (after a retry: the better one).
  final List<PlayOutcome> outcomes;
  final bool paused;
  final int elapsedMs;
  final bool answerPhaseStarted;
  final PlayerAnswer? lastAnswer;

  /// How the answer just given was graded, for the feedback. After a retry
  /// this can differ from [lastOutcome], which keeps the better attempt.
  final PuzzleOutcome? lastAttempt;

  /// The hint taken on the current puzzle (Practice only).
  final Hint? hint;

  /// Playing the one allowed retry of the current puzzle (Practice only).
  final bool retrying;

  /// Increases on each retry so the puzzle view restarts from scratch.
  final int attempt;

  Puzzle get puzzle => puzzles[index];
  PlayOutcome? get lastOutcome => outcomes.length > index ? outcomes[index] : null;
  bool get isPractice => kind == PlayKind.practice;

  /// Hints exist in Practice only, and not for Reaction.
  bool get canHint =>
      isPractice && phase == DailyPhase.playing && hint == null && hintFor(puzzle) != null;

  /// One retry after a not-fully-correct first attempt, Practice only.
  bool get canRetry =>
      isPractice &&
      phase == DailyPhase.feedback &&
      lastOutcome != null &&
      !lastOutcome!.retried &&
      !lastOutcome!.outcome.isFullyCorrect;

  /// The retry just played scored less than the first try, whose points stay.
  bool get firstTryPointsKept =>
      (lastOutcome?.retried ?? false) &&
      lastAttempt != null &&
      lastAttempt!.score.total < lastOutcome!.outcome.score.total;

  int get score => outcomes.fold(0, (s, o) => s + o.outcome.score.total);

  PlayState copyWith({
    int? index,
    DailyPhase? phase,
    List<PlayOutcome>? outcomes,
    bool? paused,
    int? elapsedMs,
    bool? answerPhaseStarted,
    PlayerAnswer? lastAnswer,
    PuzzleOutcome? lastAttempt,
    bool clearLastAnswer = false,
    Hint? hint,
    bool clearHint = false,
    bool? retrying,
    int? attempt,
  }) => PlayState(
    playId: playId,
    kind: kind,
    puzzles: puzzles,
    index: index ?? this.index,
    phase: phase ?? this.phase,
    outcomes: outcomes ?? this.outcomes,
    paused: paused ?? this.paused,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    answerPhaseStarted: answerPhaseStarted ?? this.answerPhaseStarted,
    lastAnswer: clearLastAnswer ? null : (lastAnswer ?? this.lastAnswer),
    lastAttempt: clearLastAnswer ? null : (lastAttempt ?? this.lastAttempt),
    hint: clearHint ? null : (hint ?? this.hint),
    retrying: retrying ?? this.retrying,
    attempt: attempt ?? this.attempt,
  );
}

class PlayUnavailable implements Exception {
  const PlayUnavailable(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Runs one Practice session or challenge play: timing, hints, retry,
/// grading and per-puzzle persistence with resume. Uses the same scoring
/// as the Daily 5 but never touches Daily sessions, streaks or Brain Score.
class PlayController extends AsyncNotifier<PlayState> {
  PlayController(this.playId);

  final int playId;

  static const _tick = Duration(milliseconds: 200);
  static const _checkpointEveryMs = 2000;

  PuzzleTimer _timer = PuzzleTimer();
  Timer? _ticker;
  int _lastCheckpointMs = 0;
  bool _submitting = false;
  late PlayRepository _repo;
  PlayState? _current;

  @override
  Future<PlayState> build() async {
    ref.onDispose(_onDispose);
    final bank = await ref.watch(practiceBankProvider.future);
    final repo = _repo = ref.read(playRepositoryProvider);
    final stored = await repo.play(playId);
    if (stored == null) throw const PlayUnavailable('This session could not be found.');
    if (stored.status == PlayStatus.abandoned) {
      // A newer session of the same kind replaced it; it has no results
      // screen, so don't pretend it finished.
      throw const PlayUnavailable('This session was replaced by a newer one.');
    }
    final puzzles = <Puzzle>[];
    for (final id in stored.puzzleIds) {
      final p = bank.byId(id);
      if (p == null) {
        throw const PlayUnavailable('This session uses puzzles that are not in this app version.');
      }
      puzzles.add(p);
    }
    if (stored.isCompleted) {
      return _current = PlayState(
        playId: playId,
        kind: stored.kind,
        puzzles: puzzles,
        index: puzzles.length - 1,
        phase: DailyPhase.completed,
        outcomes: stored.results,
      );
    }
    final index = stored.currentIndex.clamp(0, puzzles.length - 1);
    _timer = PuzzleTimer(initialElapsedMs: stored.currentElapsedMs);
    _lastCheckpointMs = stored.currentElapsedMs;
    return _current = PlayState(
      playId: playId,
      kind: stored.kind,
      puzzles: puzzles,
      index: index,
      phase: DailyPhase.intro,
      outcomes: stored.results,
      elapsedMs: stored.currentElapsedMs,
      hint: stored.currentHintUsed ? hintFor(puzzles[index]) : null,
    );
  }

  PlayState? get _s => state.value;

  void _emit(PlayState next) {
    _current = next;
    state = AsyncData(next);
  }

  void startPuzzle() {
    final s = _s;
    if (s == null || s.phase != DailyPhase.intro) return;
    final category = s.puzzle.category;
    // Same rule as the Daily: a resumed Memory puzzle never re-shows symbols.
    final timed =
        category != PuzzleCategory.reaction &&
        (category != PuzzleCategory.memory || s.elapsedMs > 0);
    _emit(s.copyWith(phase: DailyPhase.playing, answerPhaseStarted: timed, clearLastAnswer: true));
    if (timed) _timer.start();
    _startTicker();
  }

  void beginAnswerPhase() {
    final s = _s;
    if (s == null || s.phase != DailyPhase.playing || s.answerPhaseStarted) return;
    _emit(s.copyWith(answerPhaseStarted: true));
    if (!s.paused) _timer.start();
  }

  /// Takes the hint for the current puzzle (Practice only). The puzzle's
  /// speed bonus becomes 0, also if the player leaves and resumes. For
  /// Memory, only once the symbols are hidden.
  void takeHint() {
    final s = _s;
    if (s == null || !s.canHint || !s.answerPhaseStarted) return;
    _emit(s.copyWith(hint: hintFor(s.puzzle)));
    if (!s.retrying) unawaited(_repo.saveHint(playId, s.index, _timer.elapsedMs));
  }

  Future<void> submit(PlayerAnswer? answer, {bool timedOut = false}) async {
    final s = _s;
    if (s == null || s.phase != DailyPhase.playing || _submitting) return;
    _submitting = true;
    try {
      _timer.pause();
      _stopTicker();
      var outcome = evaluatePuzzle(
        puzzle: s.puzzle,
        answer: answer,
        answerTimeMs: _timer.elapsedMs,
        timedOut: timedOut,
      );
      final hintUsed = s.hint != null || (s.retrying && (s.lastOutcome?.hintUsed ?? false));
      if (hintUsed || s.retrying) outcome = outcome.withoutSpeedBonus();
      final now = clock.now().toUtc();
      final List<PlayOutcome> outcomes;
      if (s.retrying) {
        final best = await _repo.recordRetry(
          id: playId,
          position: s.index,
          outcome: outcome,
          answer: answer,
        );
        final first = s.lastOutcome!;
        outcomes = [...s.outcomes]
          ..[s.index] = PlayOutcome(
            outcome: best,
            hintUsed: hintUsed,
            retried: true,
            firstTryCorrect: first.firstTryCorrect,
          );
      } else {
        await _repo.recordOutcome(
          id: playId,
          position: s.index,
          outcome: outcome,
          answer: answer,
          hintUsed: hintUsed,
          nowUtc: now,
        );
        outcomes = [
          ...s.outcomes,
          PlayOutcome(
            outcome: outcome,
            hintUsed: hintUsed,
            retried: false,
            firstTryCorrect: outcome.isFullyCorrect,
          ),
        ];
      }
      if (!ref.mounted) return;
      _emit(
        s.copyWith(
          phase: DailyPhase.feedback,
          outcomes: outcomes,
          elapsedMs: _timer.elapsedMs,
          lastAnswer: answer,
          lastAttempt: outcome,
          paused: false,
        ),
      );
    } finally {
      _submitting = false;
    }
  }

  /// Plays the current puzzle again (Practice, once, after a miss).
  void retry() {
    final s = _s;
    if (s == null || !s.canRetry) return;
    _timer = PuzzleTimer();
    _lastCheckpointMs = 0;
    _emit(
      s.copyWith(
        phase: DailyPhase.intro,
        elapsedMs: 0,
        answerPhaseStarted: false,
        clearLastAnswer: true,
        retrying: true,
        attempt: s.attempt + 1,
      ),
    );
  }

  Future<void> next() async {
    final s = _s;
    if (s == null || s.phase != DailyPhase.feedback) return;
    if (s.index >= s.puzzles.length - 1) {
      // The last result already completed the play in the database.
      try {
        await ref.read(achievementNotifierProvider.notifier).check();
      } on Object {
        // Achievements never block finishing; retried at the next check.
      }
      if (!ref.mounted) return;
      _emit(s.copyWith(phase: DailyPhase.completed));
      return;
    }
    _timer = PuzzleTimer();
    _lastCheckpointMs = 0;
    _emit(
      s.copyWith(
        index: s.index + 1,
        phase: DailyPhase.intro,
        elapsedMs: 0,
        answerPhaseStarted: false,
        clearLastAnswer: true,
        clearHint: true,
        retrying: false,
      ),
    );
  }

  void pause() {
    final s = _s;
    // While an answer is being saved the timer has already stopped; saving
    // its time now would land on the next puzzle.
    if (s == null || s.phase != DailyPhase.playing || s.paused || _submitting) return;
    _timer.pause();
    _emit(s.copyWith(paused: true, elapsedMs: _timer.elapsedMs));
    if (!s.retrying) unawaited(_repo.saveElapsed(playId, _timer.elapsedMs));
  }

  void resume() {
    final s = _s;
    if (s == null || !s.paused) return;
    _emit(s.copyWith(paused: false));
    if (s.answerPhaseStarted && s.puzzle.category != PuzzleCategory.reaction) _timer.start();
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(_tick, (_) => _onTick());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  void _onTick() {
    final s = _s;
    if (s == null || s.phase != DailyPhase.playing || s.paused || !_timer.isRunning) return;
    final elapsed = _timer.elapsedMs;
    if (elapsed >= s.puzzle.timeLimitMs) {
      unawaited(submit(null, timedOut: true));
      return;
    }
    _emit(s.copyWith(elapsedMs: elapsed));
    if (!s.retrying && elapsed - _lastCheckpointMs >= _checkpointEveryMs) {
      _lastCheckpointMs = elapsed;
      unawaited(_repo.saveElapsed(playId, elapsed));
    }
  }

  void _onDispose() {
    _stopTicker();
    final s = _current;
    if (s != null && s.phase == DailyPhase.playing && !s.retrying && _timer.isRunning) {
      _timer.pause();
      unawaited(_repo.saveElapsed(playId, _timer.elapsedMs));
    }
  }
}

final playControllerProvider = AsyncNotifierProvider.autoDispose
    .family<PlayController, PlayState, int>(PlayController.new, retry: (_, _) => null);
