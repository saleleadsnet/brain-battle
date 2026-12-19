import 'package:brain_battle/core/hashing.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final v = vectors('hashing_v1.json');

  test('fnv1a32 matches shared vectors and known FNV values', () {
    expect(fnv1a32(''), 0x811C9DC5);
    expect(fnv1a32('a'), 0xE40C292C);
    expect(fnv1a32('foobar'), 0xBF9CF968);
    for (final c in (v['fnv1a32'] as List).cast<Map<String, Object?>>()) {
      expect(fnv1a32(c['input'] as String), c['hash'], reason: '${c['input']}');
    }
  });

  test('imul32 wraps like Math.imul >>> 0', () {
    expect(imul32(0xFFFFFFFF, 0xFFFFFFFF), 1);
    expect(imul32(0x12345678, 0x9ABCDEF0), (0x12345678 * 0x9ABCDEF0) & 0xFFFFFFFF);
    expect(imul32(3, 5), 15);
  });

  test('mulberry32 matches shared vectors', () {
    for (final c in (v['mulberry32'] as List).cast<Map<String, Object?>>()) {
      final rng = Mulberry32(c['seed'] as int);
      expect([for (var i = 0; i < 5; i++) rng.nextUint32()], c['first5']);
    }
  });

  test('deterministicShuffle matches shared vectors and does not mutate input', () {
    for (final c in (v['shuffle'] as List).cast<Map<String, Object?>>()) {
      final input = List<int>.from(c['input'] as List);
      final copy = List<int>.of(input);
      expect(deterministicShuffle(input, c['seed'] as int), c['output']);
      expect(input, copy);
    }
  });

  test('nextInt rejects non-positive bounds', () {
    expect(() => Mulberry32(1).nextInt(0), throwsArgumentError);
  });
}
