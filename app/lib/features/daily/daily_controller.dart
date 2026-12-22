import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../data/progress_repository.dart';
import '../../domain/daily_selection.dart';
import '../../domain/daily_summary.dart';
import '../../domain/grading.dart';
import '../../domain/models/answer.dart';
import '../../domain/models/puzzle.dart';
import '../../domain/models/puzzle_category.dart';
import '../../domain/progression.dart';
import '../../domain/puzzle_timer.dart';
import '../achievements/achievement_notifier.dart';
import '../home/home_status.dart';

enum DailyPhase { intro, playing, feedback, completed }

/// The Daily 5 in progress.
class DailyPlayState {
  const DailyPlayState({
    required this.dateKey,
    required this.puzzles,
    required this.index,
    required this.phase,
    required this.outcomes,
    this.paused = false,
    this.elapsedMs = 0,
    this.answerPhaseStarted = false,
    this.lastAnswer,
    this.resumed = false,
  });

  final String dateKey;
  final List<Puzzle> puzzles;
  final int index;
  final DailyPhase phase;
  final List<PuzzleOutcome> outcomes;
  final bool paused;

  /// Answer time spent on the current puzzle.
  final int elapsedMs;

  /// True once the timed answer phase of the current puzzle began (after a
  /// Memory display phase). Used so pausing never re-shows hidden content.
  final bool answerPhaseStarted;
  final PlayerAnswer? lastAnswer;

  /// True when this session was restored after the app was closed.
  final bool resumed;

  Puzzle get puzzle => puzzles[index];
  PuzzleOutcome? get lastOutcome => outcomes.length > index ? outcomes[index] : null;
  DailySummary get summary => DailySummary(outcomes);

  DailyPlayState copyWith({
    int? index,
    DailyPhase? phase,
    List<PuzzleOutcome>? outcomes,
    bool? paused,
    int? elapsedMs,
    bool? answerPhaseStarted,
    PlayerAnswer? lastAnswer,
    bool clearLastAnswer = false,
    bool? resumed,
  }) => DailyPlayState(
    dateKey: dateKey,
    puzzles: puzzles,
    index: index ?? this.index,
    phase: phase ?? this.phase,
    outcomes: outcomes ?? this.outcomes,
    paused: paused ?? this.paused,
    elapsedMs: elapsedMs ?? this.elapsedMs,
    answerPhaseStarted: answerPhaseStarted ?? this.answerPhaseStarted,
    lastAnswer: clearLastAnswer ? null : (lastAnswer ?? this.lastAnswer),
    resumed: resumed ?? this.resumed,
  );
}

/// Why today's Daily 5 cannot be played.
class DailyUnavailable implements Exception {
  const DailyUnavailable(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Runs today's offline Daily 5: selection, timing, grading, persistence and
/// resume. All rules live in `domain/`; this class only orchestrates.
class DailyController extends AsyncNotifier<DailyPlayState> {
  static const _tick = Duration(milliseconds: 200);
  static const _checkpointEveryMs = 2000;

  PuzzleTimer _timer = PuzzleTimer();
  Timer? _ticker;
  int _lastCheckpointMs = 0;
  bool _submitting = false;

  late ProgressRepository _repo;

  @override
  Future<DailyPlayState> build() async {
    ref.onDispose(_onDispose);
    final bank = await ref.watch(puzzleBankProvider.future);
    final repo = _repo = ref.read(progressRepositoryProvider);
    final key = todayKey();

    var stored = await repo.session(key);
    if (stored == null) {
      if (await repo.cloudDay(key) != null) {
        throw const DailyUnavailable('You already played today\'s Daily 5 on another phone.');
      }
      if (isClockBehind(key, await repo.latestPlayedDay())) {
        throw const DailyUnavailable(
          'Your device date is earlier than a Daily 5 you already played. '
          'Check the date and time settings.',
        );
      }
      final picked = selectDailyPuzzles(bank, key);
      stored = await repo.startSession(
        dateKey: key,
        bankVersion: bank.bankVersion,
        puzzleIds: [for (final p in picked) p.id],
        nowUtc: clock.now().toUtc(),
      );
    }

    if (stored.isVerified) {
      // Online puzzles are not in the bundled bank; only results can be shown.
      if (stored.isCompleted) {
        return _initial(
          DailyPlayState(
            dateKey: key,
            puzzles: const [],
            index: 0,
            phase: DailyPhase.completed,
            outcomes: stored.outcomes,
          ),
        );
      }
      throw const DailyUnavailable(
        'You started today\'s Daily 5 online. Go back to Home to continue it.',
      );
    }

    final puzzles = <Puzzle>[];
    for (final id in stored.puzzleIds) {
      final p = bank.byId(id);
      if (p == null) {
        throw DailyUnavailable('Puzzle $id from today\'s set is missing in this app version.');
      }
      puzzles.add(p);
    }

    // All five answered but not marked completed (an app closed on the last
    // feedback screen by a build before the Phase 1 review fix): finish it
    // now instead of replaying the last puzzle.
    if (!stored.isCompleted && stored.outcomes.length >= puzzles.length) {
      await repo.completeSession(
        dateKey: key,
        totalScore: DailySummary(stored.outcomes.take(puzzles.length).toList()).totalScore,
        nowUtc: clock.now().toUtc(),
      );
      stored = (await repo.session(key))!;
    }

    if (stored.isCompleted) {
      return _initial(
        DailyPlayState(
          dateKey: key,
          puzzles: puzzles,
          index: puzzles.length - 1,
          phase: DailyPhase.completed,
          outcomes: stored.outcomes,
        ),
      );
    }

    final index = stored.currentIndex.clamp(0, puzzles.length - 1);
    _timer = PuzzleTimer(initialElapsedMs: stored.currentElapsedMs);
    _lastCheckpointMs = stored.currentElapsedMs;
    return _initial(
      DailyPlayState(
        dateKey: key,
        puzzles: puzzles,
        index: index,
        phase: DailyPhase.intro,
        outcomes: stored.outcomes,
        elapsedMs: stored.currentElapsedMs,
        resumed: stored.currentIndex > 0 || stored.currentElapsedMs > 0,
      ),
    );
  }

  DailyPlayState? get _s => state.value;

  /// Last emitted state; readable in onDispose, where `state` is not.
  DailyPlayState? _current;

  void _emit(DailyPlayState next) {
    _current = next;
    state = AsyncData(next);
  }

  DailyPlayState _initial(DailyPlayState s) => _current = s;

  /// Intro → playing. Memory waits for its display phase before timing;
  /// Reaction measures its own trials and has no answer timer.
  void startPuzzle() {
    final s = _s;
    if (s == null || s.phase != DailyPhase.intro) return;
    final category = s.puzzle.category;
    // A Memory puzzle resumed after its answer phase began (time already
    // spent) must not show its symbols again (D-24).
    final timed =
        category != PuzzleCategory.reaction &&
        (category != PuzzleCategory.memory || s.elapsedMs > 0);
    _emit(s.copyWith(phase: DailyPhase.playing, answerPhaseStarted: timed, clearLastAnswer: true));
    if (timed) _timer.start();
    _startTicker();
  }

  /// Called by the Memory view when the symbols are hidden.
  void beginAnswerPhase() {
    final s = _s;
    if (s == null || s.phase != DailyPhase.playing || s.answerPhaseStarted) return;
    _emit(s.copyWith(answerPhaseStarted: true));
    if (!s.paused) _timer.start();
  }

  Future<void> submit(PlayerAnswer? answer, {bool timedOut = false}) async {
    final s = _s;
    if (s == null || s.phase != DailyPhase.playing || _submitting) return;
    _submitting = true;
    try {
      _timer.pause();
      _stopTicker();
      final outcome = evaluatePuzzle(
        puzzle: s.puzzle,
        answer: answer,
        answerTimeMs: _timer.elapsedMs,
        timedOut: timedOut,
      );
      await _repo.recordOutcome(
        dateKey: s.dateKey,
        position: s.index,
        outcome: outcome,
        answer: answer,
        nowUtc: clock.now().toUtc(),
      );
      if (!ref.mounted) return;
      _emit(
        s.copyWith(
          phase: DailyPhase.feedback,
          outcomes: [...s.outcomes, outcome],
          elapsedMs: _timer.elapsedMs,
          lastAnswer: answer,
          paused: false,
        ),
      );
      ref.invalidate(homeStatusProvider);
    } finally {
      _submitting = false;
    }
  }

  /// Achievements never block finishing the Daily 5.
  Future<void> _checkAchievements() async {
    try {
      await ref.read(achievementNotifierProvider.notifier).check();
    } on Object {
      // Retried at the next start-up or completion.
    }
  }

  /// Feedback → next intro, or completes the Daily 5 after the fifth puzzle.
  Future<void> next() async {
    final s = _s;
    if (s == null || s.phase != DailyPhase.feedback) return;
    if (s.index >= s.puzzles.length - 1) {
      await _repo.completeSession(
        dateKey: s.dateKey,
        totalScore: s.summary.totalScore,
        nowUtc: clock.now().toUtc(),
      );
      if (!ref.mounted) return;
      await _checkAchievements();
      if (!ref.mounted) return;
      _emit(s.copyWith(phase: DailyPhase.completed));
      ref.invalidate(homeStatusProvider);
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
        resumed: false,
      ),
    );
  }

  /// Pauses the timer and hides the puzzle (backgrounding or pause button).
  void pause() {
    final s = _s;
    // While an answer is being saved the timer has already stopped; saving
    // its time now would land on the next puzzle.
    if (s == null || s.phase != DailyPhase.playing || s.paused || _submitting) return;
    _timer.pause();
    _emit(s.copyWith(paused: true, elapsedMs: _timer.elapsedMs));
    unawaited(_repo.saveElapsed(s.dateKey, _timer.elapsedMs));
  }

  void resume() {
    final s = _s;
    if (s == null || !s.paused) return;
    _emit(s.copyWith(paused: false));
    if (s.answerPhaseStarted && s.puzzle.category != PuzzleCategory.reaction) {
      _timer.start();
    }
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
    if (elapsed - _lastCheckpointMs >= _checkpointEveryMs) {
      _lastCheckpointMs = elapsed;
      unawaited(_repo.saveElapsed(s.dateKey, elapsed));
    }
  }

  void _onDispose() {
    _stopTicker();
    final s = _current;
    if (s != null && s.phase == DailyPhase.playing && _timer.isRunning) {
      _timer.pause();
      unawaited(_repo.saveElapsed(s.dateKey, _timer.elapsedMs));
    }
  }
}

final dailyControllerProvider = AsyncNotifierProvider.autoDispose<DailyController, DailyPlayState>(
  DailyController.new,
  // A missing or blocked daily is not a transient error: do not auto-retry.
  retry: (_, _) => null,
);
