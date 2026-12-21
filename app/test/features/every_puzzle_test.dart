import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/app/theme/app_theme.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/features/puzzles/puzzle_view.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold, Brightness;
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/app_harness.dart';
import '../helpers/play.dart';

/// Renders every puzzle in the shipped bank on a small phone, answers it
/// correctly through the UI, and checks the domain grades it fully correct.
/// This proves each bundled Daily and Practice puzzle is playable.
void main() {
  for (final p in [...testBank.puzzles, ...testPracticeBank.puzzles]) {
    testWidgets('${p.id} (${p.category.id}) is playable and gradable', (tester) async {
      usePhoneSize(tester, size: const Size(360, 640));
      SharedPreferences.setMockInitialValues({'settings.sound': false, 'settings.haptics': false});
      final prefs = await SharedPreferences.getInstance();
      PlayerAnswer? submitted;
      var answerPhase = false;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
          child: MaterialApp(
            theme: buildTheme(Brightness.light),
            home: Scaffold(
              body: StatefulBuilder(
                builder: (context, setState) => PuzzleView(
                  puzzle: p,
                  paused: false,
                  answerPhaseStarted: answerPhase,
                  onAnswerPhase: () => setState(() => answerPhase = true),
                  onSubmit: (a) => submitted = a,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await _answer(tester, p);
      expect(submitted, isNotNull);
      final grade = gradeAnswer(p, submitted);
      expect(grade.isFullyCorrect, isTrue, reason: '${submitted!.toJson()}');
      if (p.content is MemoryGridContent || p.content is MemorySequenceContent) {
        expect(answerPhase, isTrue);
      }
    });
  }
}

Future<void> _answer(WidgetTester tester, Puzzle p) async {
  final content = p.content;
  switch (content) {
    case MemoryGridContent():
      await settle(tester, Duration(milliseconds: content.displayMs + 200));
      for (final c in content.targets) {
        await tapKey(tester, 'cell-$c');
      }
      await tapKey(tester, 'submit');
    case MemorySequenceContent():
      await settle(tester, Duration(milliseconds: content.displayMs + 200));
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
    case OddOneOutContent():
      await tapKey(tester, 'tile-${p.accepted.single}');
      await tapKey(tester, 'submit');
    case ReactionContent():
      for (final delay in content.delaysMs) {
        await tester.pump(Duration(milliseconds: delay));
        await tester.pump(const Duration(milliseconds: 280));
        await tester.tap(find.byKey(const ValueKey('reaction-arena')));
        await tester.pump(const Duration(milliseconds: 700));
      }
    case TextContent():
      await tapKey(tester, 'option-${p.accepted.single}');
      await tapKey(tester, 'submit');
  }
}
