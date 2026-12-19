import 'dart:math' as math;

import 'package:brain_battle/app/theme/brain_colors.dart';
import 'package:brain_battle/domain/models/puzzle_category.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

double _lum(Color c) {
  double ch(double v) => v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  for (final (name, c) in [('dark', BrainColors.dark), ('light', BrainColors.light)]) {
    group('$name theme meets WCAG 2.2 AA', () {
      test('body text ≥ 4.5:1', () {
        for (final bg in [c.bg, c.surface, c.surfaceHigh]) {
          expect(contrast(c.textHigh, bg), greaterThanOrEqualTo(4.5));
          expect(contrast(c.textMid, bg), greaterThanOrEqualTo(4.5));
        }
        expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
        expect(contrast(c.onAccent, c.accent), greaterThanOrEqualTo(4.5));
      });

      test('icons and state colours ≥ 3:1 on surfaces', () {
        for (final bg in [c.bg, c.surface]) {
          for (final fg in [
            c.primary,
            c.success,
            c.error,
            ...PuzzleCategory.values.map(c.category),
          ]) {
            expect(contrast(fg, bg), greaterThanOrEqualTo(3.0), reason: '$fg on $bg');
          }
        }
      });
    });
  }
}
