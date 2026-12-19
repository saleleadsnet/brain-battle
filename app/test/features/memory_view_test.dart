import 'package:brain_battle/app/theme/app_theme.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/features/puzzles/memory_puzzle_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialApp, Scaffold, Brightness;

import '../helpers/app_harness.dart';
import '../helpers/play.dart';

void main() {
  final p = testBank
      .playable(PuzzleCategory.memory, PuzzlePool.daily)
      .firstWhere(
        (p) => p.content is MemoryGridContent && (p.content as MemoryGridContent).cellCount == 16,
      );
  final content = p.content as MemoryGridContent;

  Future<void> pumpView(
    WidgetTester tester, {
    required bool paused,
    required void Function() onAnswer,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.dark),
      home: Scaffold(
        body: MemoryGridView(
          puzzle: p,
          content: content,
          paused: paused,
          answerPhaseStarted: false,
          onAnswerPhase: onAnswer,
          onSubmit: (_) {},
        ),
      ),
    ),
  );

  int starCells(WidgetTester tester) =>
      find.bySemanticsLabel(RegExp(r'^Tile \d+, star')).evaluate().length;

  testWidgets('shows stars only on target tiles, then hides them', (tester) async {
    usePhoneSize(tester);
    final handle = tester.ensureSemantics();
    var answered = false;
    await pumpView(tester, paused: false, onAnswer: () => answered = true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(starCells(tester), content.targets.length);
    for (final t in content.targets) {
      expect(find.bySemanticsLabel(RegExp('^Tile ${t + 1}, star')), findsOneWidget);
    }
    await settle(tester, Duration(milliseconds: content.displayMs + 100));
    expect(answered, isTrue);
    expect(starCells(tester), 0);
    handle.dispose();
  });

  testWidgets('pausing during the display phase stops it from ending', (tester) async {
    usePhoneSize(tester);
    var answered = false;
    await pumpView(tester, paused: false, onAnswer: () => answered = true);
    await tester.pump(const Duration(milliseconds: 500));
    await pumpView(tester, paused: true, onAnswer: () => answered = true);
    await settle(tester, Duration(milliseconds: content.displayMs * 2));
    expect(answered, isFalse);
    await pumpView(tester, paused: false, onAnswer: () => answered = true);
    await settle(tester, Duration(milliseconds: content.displayMs + 200));
    expect(answered, isTrue);
  });
}
