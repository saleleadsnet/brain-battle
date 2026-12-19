import 'package:brain_battle/domain/puzzle_timer.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('counts only running time and excludes pauses', () {
    fakeAsync((async) {
      final t = PuzzleTimer();
      async.elapse(const Duration(seconds: 3));
      expect(t.elapsedMs, 0); // not started
      t.start();
      async.elapse(const Duration(milliseconds: 2500));
      t.pause();
      async.elapse(const Duration(minutes: 5)); // backgrounded
      t.start();
      async.elapse(const Duration(milliseconds: 500));
      expect(t.elapsedMs, 3000);
    });
  });

  test('restores saved elapsed time', () {
    fakeAsync((async) {
      final t = PuzzleTimer(initialElapsedMs: 12000)..start();
      async.elapse(const Duration(seconds: 1));
      expect(t.elapsedMs, 13000);
    });
  });
}
