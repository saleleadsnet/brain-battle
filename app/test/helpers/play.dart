import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'app_harness.dart';

/// Sets a phone-sized surface (411×891 dp) and resets it after the test.
void usePhoneSize(WidgetTester tester, {Size size = const Size(411, 891), double textScale = 1.0}) {
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 50));
}

/// Plays the puzzle currently on screen. With [correct] it answers right
/// (reaction: 300 ms taps); otherwise it answers wrong (reaction: early taps).
Future<void> playPuzzle(WidgetTester tester, Puzzle p, {bool correct = true}) async {
  await tapKey(tester, 'start');
  final content = p.content;
  switch (content) {
    case MemoryGridContent():
      await settle(tester, Duration(milliseconds: content.displayMs + 200));
      final cells = correct
          ? content.targets
          : [for (var i = 0; i < content.cellCount; i++) i]
                .where((i) => !content.targets.contains(i))
                .take(content.targets.length);
      for (final c in cells) {
        await tapKey(tester, 'cell-$c');
      }
      await tapKey(tester, 'submit');
    case MemorySequenceContent():
      await settle(tester, Duration(milliseconds: content.displayMs + 200));
      await _choose(tester, p, correct);
    case OddOneOutContent():
      final odd = content.computeOddIndex()!;
      await tapKey(tester, 'tile-${correct ? odd : (odd + 1) % content.cells.length}');
      await tapKey(tester, 'submit');
    case ReactionContent():
      for (final delay in content.delaysMs) {
        if (correct) {
          await tester.pump(Duration(milliseconds: delay));
          await tester.pump(const Duration(milliseconds: 300));
        } else {
          await tester.pump(const Duration(milliseconds: 100));
        }
        await tester.tap(find.byKey(const ValueKey('reaction-arena')));
        // The result shows for exactly 700 ms before the next trial starts.
        await tester.pump(const Duration(milliseconds: 700));
      }
    case TextContent():
      await _choose(tester, p, correct);
  }
  await settle(tester, const Duration(milliseconds: 300));
}

Future<void> _choose(WidgetTester tester, Puzzle p, bool correct) async {
  final option = correct ? p.accepted.single : p.options.firstWhere((o) => o != p.accepted.single);
  await tapKey(tester, 'option-$option');
  await tapKey(tester, 'submit');
}

bool isTimed(Puzzle p) => p.category != PuzzleCategory.reaction;

/// Like [tapKey] for a widget further down a lazily built list.
Future<void> scrollAndTapKey(WidgetTester tester, String key) async {
  final finder = find.byKey(ValueKey(key));
  await tester.scrollUntilVisible(finder, 200, scrollable: find.byType(Scrollable).last);
  await tapKey(tester, key);
}
