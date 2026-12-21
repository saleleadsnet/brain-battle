import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:brain_battle/app/theme/app_theme.dart';
import 'package:brain_battle/features/share/result_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const daily = ResultCardData(
  title: 'Daily 5',
  score: 812,
  correct: 4,
  total: 5,
  streakDays: 6,
  dateLabel: '2027-01-07',
  message: 'Can you beat my Daily 5?',
);

Future<Uint8List> render(WidgetTester tester, ResultCardData data, {required bool dark}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.light),
      home: Center(
        child: RepaintBoundary(
          key: key,
          child: ResultCard(data: data, dark: dark),
        ),
      ),
    ),
  );
  return (await tester.runAsync(() => renderBoundaryToPng(key)))!;
}

void main() {
  testWidgets('renders a real PNG in light and dark styles', (tester) async {
    for (final dark in [false, true]) {
      final png = await render(tester, daily, dark: dark);
      expect(png.sublist(0, 8), [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]);
      final size = await tester.runAsync(() async {
        final codec = await ui.instantiateImageCodec(png);
        final frame = await codec.getNextFrame();
        return (frame.image.width, frame.image.height);
      });
      expect(size, (
        (resultCardSize.width * resultCardPixelRatio).round(),
        (resultCardSize.height * resultCardPixelRatio).round(),
      ));
    }
  });

  testWidgets('shows only the stored result: score, accuracy, streak, date, message', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Center(child: ResultCard(data: daily, dark: false)),
      ),
    );
    for (final s in [
      'Brain Battle',
      'Daily 5',
      '812',
      '4/5',
      '80% accuracy',
      'days streak',
      '2027-01-07',
      'Can you beat my Daily 5?',
    ]) {
      expect(find.textContaining(s), findsWidgets, reason: s);
    }
  });

  testWidgets('Practice and challenge cards have no streak', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark),
        home: const Center(
          child: ResultCard(
            data: ResultCardData(
              title: 'Friend challenge',
              score: 700,
              correct: 3,
              total: 5,
              dateLabel: '7 Jan 2027',
              message: 'Beat me:',
              code: 'BB-2020-0002',
            ),
            dark: true,
          ),
        ),
      ),
    );
    expect(find.textContaining('streak'), findsNothing);
    // The code appears once, after the message.
    expect(find.text('Beat me: BB-2020-0002'), findsOneWidget);
  });
}
