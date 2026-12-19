import 'dart:math';

import 'package:brain_battle/domain/challenge_code.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/fixtures.dart';

void main() {
  final v = vectors('challenge_codes_v1.json');

  group('shared vectors (independent Python reference)', () {
    test('encode matches every vector', () {
      for (final c in (v['codes']! as List).cast<Map<String, Object?>>()) {
        final code = ChallengeCode(bankMajor: c['bankMajor']! as int, seed: c['seed']! as int);
        expect(code.version, c['version']);
        expect(code.checksum, c['checksum'], reason: '$c');
        expect(code.canonical, c['code']);
        expect(code.display, c['display']);
      }
    });

    test('parse matches every vector, including errors', () {
      for (final c in (v['parse']! as List).cast<Map<String, Object?>>()) {
        final input = c['input']! as String;
        if (c.containsKey('error')) {
          expect(
            () => ChallengeCode.parse(input),
            throwsA(isA<ChallengeCodeException>().having((e) => e.error.name, 'error', c['error'])),
            reason: input,
          );
        } else {
          final code = ChallengeCode.parse(input);
          expect(code.canonical, c['code'], reason: input);
          expect(code.bankMajor, c['bankMajor']);
          expect(code.seed, c['seed']);
        }
      }
    });
  });

  test('round trip for random codes across the whole range', () {
    final rng = Random(1);
    for (var i = 0; i < 2000; i++) {
      final code = ChallengeCode(
        bankMajor: 1 + rng.nextInt(maxBankMajor),
        seed: rng.nextInt(maxSeed + 1),
      );
      expect(code.canonical, hasLength(8));
      expect(ChallengeCode.parse(code.canonical), code);
      expect(ChallengeCode.parse(code.display), code);
      expect(ChallengeCode.parse(code.display.toLowerCase()), code);
    }
  });

  test('payload layout is version(4) | major(10) | seed(22) | crc(4)', () {
    final code = ChallengeCode(bankMajor: 0x3FF, seed: 0x3FFFFF);
    expect(code.payload >> 36, 1);
    expect((code.payload >> 26) & 0x3FF, 0x3FF);
    expect((code.payload >> 4) & 0x3FFFFF, 0x3FFFFF);
    expect(code.payload & 0xF, code.checksum);
    expect(code.payload < (1 << 40), isTrue);
  });

  test('CRC-4 detects every single-bit error in the 40-bit payload', () {
    final rng = Random(2);
    for (var n = 0; n < 200; n++) {
      final code = ChallengeCode(bankMajor: 1, seed: rng.nextInt(maxSeed + 1));
      for (var bit = 0; bit < 40; bit++) {
        final bad = code.payload ^ (1 << bit);
        expect(crc4(bad >> 4) == (bad & 0xF), isFalse, reason: 'bit $bit');
      }
    }
  });

  test('Crockford look-alikes are normalised and BB prefix is optional', () {
    final code = ChallengeCode(bankMajor: 1, seed: 123456);
    final noisy = code.canonical.replaceAll('1', 'l').replaceAll('0', 'o');
    expect(ChallengeCode.parse(noisy), code);
    expect(ChallengeCode.parse('bb${code.canonical}'), code);
    expect(
      ChallengeCode.parse('  BB ${code.canonical.substring(0, 4)}_${code.canonical.substring(4)} '),
      code,
    );
  });

  test('errors have clear reasons', () {
    ChallengeCodeError err(String s) {
      try {
        ChallengeCode.parse(s);
      } on ChallengeCodeException catch (e) {
        return e.error;
      }
      fail('expected an error for "$s"');
    }

    expect(err('  '), ChallengeCodeError.empty);
    expect(err('BB-12'), ChallengeCodeError.wrongLength);
    expect(err('2020000U'), ChallengeCodeError.invalidCharacter);
    expect(err('2020000*'), ChallengeCodeError.invalidCharacter);
    for (final e in ChallengeCodeError.values) {
      expect(e.message, isNotEmpty);
    }
    expect(ChallengeCode.tryParse('nope'), isNull);
  });

  test('a future format version is rejected as unsupported, not as a typo', () {
    final future = ChallengeCode(version: 2, bankMajor: 1, seed: 5);
    expect(
      () => ChallengeCode.parse(future.canonical),
      throwsA(
        isA<ChallengeCodeException>().having(
          (e) => e.error,
          'error',
          ChallengeCodeError.unsupportedVersion,
        ),
      ),
    );
  });

  test('random codes use the given bank major and a 22-bit seed', () {
    final code = ChallengeCode.random(1, Random(3));
    expect(code.bankMajor, 1);
    expect(code.seed, inInclusiveRange(0, maxSeed));
  });

  group('parseSharedChallenge', () {
    final code = ChallengeCode(bankMajor: 1, seed: 987);

    test('reads the code and the claimed score from the share text', () {
      final shared = parseSharedChallenge(challengeShareText(code, 812))!;
      expect(shared.code, code);
      expect(shared.claimedScore, 812);
    });

    test('accepts a bare code without a score', () {
      final shared = parseSharedChallenge(code.display)!;
      expect(shared.code, code);
      expect(shared.claimedScore, isNull);
    });

    test('ignores impossible scores', () {
      final shared = parseSharedChallenge('I scored 4000! ${code.display}')!;
      expect(shared.claimedScore, isNull);
    });

    test('returns null when there is no valid code', () {
      expect(parseSharedChallenge('I scored 500, no code here'), isNull);
      expect(parseSharedChallenge(''), isNull);
    });
  });
}
