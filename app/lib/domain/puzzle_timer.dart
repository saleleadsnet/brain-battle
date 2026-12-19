import 'package:clock/clock.dart' as clk;

/// Monotonic answer timer with pause support (GDD §6.3).
///
/// Uses the zone clock from `package:clock`, so tests running in fake async
/// time drive it deterministically. Time while paused is excluded.
/// [initialElapsedMs] restores a timer saved before the app was closed.
class PuzzleTimer {
  PuzzleTimer({int initialElapsedMs = 0, clk.Clock? source})
    : _offsetMs = initialElapsedMs,
      _stopwatch = (source ?? clk.clock).stopwatch();

  final int _offsetMs;
  final Stopwatch _stopwatch;

  int get elapsedMs => _offsetMs + _stopwatch.elapsedMilliseconds;
  bool get isRunning => _stopwatch.isRunning;

  void start() => _stopwatch.start();
  void pause() => _stopwatch.stop();
}
