import 'package:brain_battle/app/providers.dart';
import 'package:brain_battle/data/settings/settings_repository.dart';
import 'package:brain_battle/domain/daily_selection.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:brain_battle/app/theme/app_theme.dart';
import 'package:brain_battle/domain/grading.dart';
import 'package:brain_battle/domain/models/answer.dart';
import 'package:brain_battle/domain/models/puzzle_content.dart';
import 'package:brain_battle/features/daily/feedback_view.dart';
import 'package:material_ui/material_ui.dart'
    show Theme, Brightness, SwitchListTile, MaterialApp, Scaffold;

import '../helpers/app_harness.dart';
import '../helpers/play.dart';

final day = DateTime.utc(2027, 1, 8, 15); // Friday
const dayKey = '2027-01-08';

void main() {
  testWidgets('first launch shows onboarding; Skip leads Home and is remembered', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create(onboardingSeen: false);
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      expect(find.text('One Daily 5'), findsOneWidget);
      await tapKey(tester, 'onboarding-next');
      await settle(tester);
      expect(find.text('Score & streaks'), findsOneWidget);
      await tapKey(tester, 'skip');
      await settle(tester);
      expect(find.text('Today\'s Daily 5'), findsOneWidget);
      expect(h.prefs.getBool('onboarding.seen'), isTrue);

      await h.kill(tester);
      await h.pump(tester);
      expect(find.text('One Daily 5'), findsNothing);
      expect(find.byKey(const ValueKey('play')), findsOneWidget);
    });
  });

  testWidgets('Home shows streak, Brain Score placeholder and reset countdown', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      expect(find.text('0 days'), findsOneWidget);
      expect(find.text('Play to get one'), findsOneWidget);
      // 15:00 UTC (plus a second of test time) → just under 9 hours to reset.
      expect(find.textContaining('New puzzles in 08:59:5'), findsOneWidget);
      expect(find.text(dayKey), findsOneWidget);
    });
  });

  testWidgets('settings toggles persist and the theme switches', (tester) async {
    usePhoneSize(tester);
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      await tester.tap(find.byTooltip('Settings'));
      await settle(tester);
      expect(Theme.of(tester.element(find.text('Settings').first)).brightness, Brightness.dark);

      await tester.tap(find.text('Light'));
      await settle(tester);
      expect(Theme.of(tester.element(find.text('Settings').first)).brightness, Brightness.light);

      await tapKey(tester, 'sound');
      await tapKey(tester, 'reduced-motion');
      await settle(tester);
      expect(h.prefs.getBool('settings.sound'), isFalse);
      expect(h.prefs.getBool('settings.reducedMotion'), isTrue);
      expect(h.prefs.getString('settings.theme'), 'light');
      expect(tester.widget<SwitchListTile>(find.byKey(const ValueKey('haptics'))).value, isTrue);

      // A fresh app reads the saved values.
      await h.kill(tester);
      final container = ProviderContainer(overrides: h.overrides());
      addTearDown(container.dispose);
      final s = container.read(settingsProvider);
      expect(
        (s.theme, s.sound, s.reducedMotion, s.haptics),
        (ThemePreference.light, false, true, true),
      );
    });
  });

  for (final (label, size) in [
    ('small 360×640', const Size(360, 640)),
    ('large 480×1000', const Size(480, 1000)),
  ]) {
    testWidgets('no overflow at 2.0 text scale on $label through a whole Daily 5', (tester) async {
      usePhoneSize(tester, size: size, textScale: 2.0);
      final h = await AppHarness.create();
      addTearDown(h.db.close);
      await atInstant(day, () async {
        await h.pump(tester);
        await tapKey(tester, 'play');
        await settle(tester);
        for (final p in selectDailyPuzzles(testBank, dayKey)) {
          await playPuzzle(tester, p);
          await tapKey(tester, 'next');
          await settle(tester);
        }
        await settle(tester, const Duration(seconds: 1));
        expect(find.text('Results'), findsOneWidget);
        // Any RenderFlex overflow above would have failed the test.
      });
    });
  }

  // Every Memory sequence feedback (long symbol names) at 2.0 text scale on
  // the smallest phone: found in the Phase 1 final review.
  testWidgets('Memory sequence feedback does not overflow at 2.0 text scale', (tester) async {
    usePhoneSize(tester, size: const Size(360, 640), textScale: 2.0);
    for (final p in testBank.puzzles.where((p) => p.content is MemorySequenceContent)) {
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(Brightness.light),
          home: Scaffold(
            body: FeedbackView(
              puzzle: p,
              outcome: evaluatePuzzle(
                puzzle: p,
                answer: ChoiceAnswer(p.accepted.single),
                answerTimeMs: 5000,
              ),
              answer: ChoiceAnswer(p.accepted.single),
              isLast: false,
              onNext: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull, reason: p.id);
    }
  });

  testWidgets('tablet width keeps content in a 600 dp column', (tester) async {
    usePhoneSize(tester, size: const Size(800, 1280));
    final h = await AppHarness.create();
    addTearDown(h.db.close);
    await atInstant(day, () async {
      await h.pump(tester);
      final play = tester.getSize(find.byKey(const ValueKey('play')));
      expect(play.width, lessThanOrEqualTo(600));
    });
  });
}
