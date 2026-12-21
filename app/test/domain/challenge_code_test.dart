import 'dart:math';

import 'package:brain_battle/domain/challenge_code.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:brain_battle/core/hashing.dart';

import '../helpers/fixtures.dart';

void main() {
  for (final file in ['challenge_codes_v1.json', 'challenge_codes_v2.json']) {
    group('shared vectors $file (independent Python reference)', () {
      final v = vectors(file);

      test('encode matches every vector', () {
        for (final c in (v['codes']! as List).cast<Map<String, Object?>>()) {
          final code = ChallengeCode(
            version: c['version']! as int,
            bankMajor: c['bankMajor']! as int,
            seed: c['seed']! as int,
          );
          expect(code.canonical, c['code'], reason: '$c');
          expect(code.display, c['display']);
          if (c.containsKey('checksum')) expect(code.checksum, c['checksum']);
          if (c.containsKey('check')) expect(code.checksum, c['check']);
          if (c.containsKey('typoSafe')) expect(code.isTypoSafe, c['typoSafe'], reason: '$c');
        }
      });

      test('parse matches every vector, including errors', () {
        for (final c in (v['parse']! as List).cast<Map<String, Object?>>()) {
          final input = c['input']! as String;
          if (c.containsKey('error')) {
            expect(
              () => ChallengeCode.parse(input),
              throwsA(
                isA<ChallengeCodeException>().having((e) => e.error.name, 'error', c['error']),
              ),
              reason: input,
            );
          } else {
            final code = ChallengeCode.parse(input);
            expect(code.canonical, c['code'], reason: input);
            expect(code.version, c['version']);
            expect(code.bankMajor, c['bankMajor']);
            expect(code.seed, c['seed']);
          }
        }
      });

      if (v.containsKey('generator')) {
        test('code generation (Mulberry32 draws, unsafe seeds skipped) matches', () {
          final g = v['generator']! as Map<String, Object?>;
          final rng = Mulberry32(g['prngSeed']! as int);
          final out = <String>[];
          var skipped = 0;
          final want = (g['codes']! as List).cast<String>();
          while (out.length < want.length) {
            final code = ChallengeCode(
              bankMajor: g['bankMajor']! as int,
              seed: rng.nextUint32() & maxSeed,
            );
            if (code.isTypoSafe) {
              out.add(code.canonical);
            } else {
              skipped++;
            }
          }
          expect(out, want);
          expect(skipped, g['skippedUnsafe']);
        });
      }
    });
  }

  group('version 2 typo detection', () {
    test('the check catches every single-character change at every position (exhaustive)', () {
      // The check is linear: changing character i by e (XOR) changes the sum
      // by α^(i+1)·e. Checking all 8 positions × 31 non-zero changes covers
      // every single substitution of every possible version-2 code.
      for (var i = 0; i < 8; i++) {
        for (var e = 1; e < 32; e++) {
          expect(gf32Mul(gf32Pow(i + 1), e), isNot(0), reason: 'position $i change $e');
        }
      }
    });

    test('the check catches every swap of two different characters (exhaustive)', () {
      // Swapping positions i and j changes the sum by (α^(i+1) + α^(j+1))·(c_i + c_j).
      for (var i = 0; i < 8; i++) {
        for (var j = i + 1; j < 8; j++) {
          final w = gf32Pow(i + 1) ^ gf32Pow(j + 1);
          for (var d = 1; d < 32; d++) {
            expect(gf32Mul(w, d), isNot(0), reason: 'swap $i,$j');
          }
        }
      }
    });

    test('every single substitution of 3,000 generated codes is rejected', () {
      final rng = Random(11);
      for (var n = 0; n < 3000; n++) {
        final code = ChallengeCode.random(1 + rng.nextInt(maxBankMajor), rng);
        final c = code.canonical;
        expect(c[0], anyOf('4', '5'));
        for (var i = 0; i < 8; i++) {
          for (final ch in crockfordAlphabet.split('')) {
            if (ch == c[i]) continue;
            final typo = c.replaceRange(i, i + 1, ch);
            expect(ChallengeCode.tryParse(typo), isNull, reason: '$c → $typo');
          }
        }
      }
    });

    test('adjacent swaps, missing and extra characters of generated codes are rejected', () {
      final rng = Random(12);
      for (var n = 0; n < 3000; n++) {
        final c = ChallengeCode.random(1, rng).canonical;
        for (var i = 0; i < 7; i++) {
          if (c[i] == c[i + 1]) continue;
          final swapped = c.substring(0, i) + c[i + 1] + c[i] + c.substring(i + 2);
          expect(ChallengeCode.tryParse(swapped), isNull, reason: '$c → $swapped');
        }
        for (var i = 0; i < 8; i++) {
          expect(ChallengeCode.tryParse(c.replaceRange(i, i + 1, '')), isNull);
          expect(ChallengeCode.tryParse(c.replaceRange(i, i, '7')), isNull);
        }
      }
    });

    test('generated codes are version 2 and typo-safe', () {
      final rng = Random(3);
      for (var n = 0; n < 500; n++) {
        final code = ChallengeCode.random(1, rng);
        expect(code.version, challengeFormatVersion);
        expect(code.seed, inInclusiveRange(0, maxSeed));
        expect(code.isTypoSafe, isTrue);
      }
    });
  });

  group('version 1 compatibility', () {
    test('valid version-1 codes are still accepted with their old values', () {
      final rng = Random(4);
      for (var n = 0; n < 2000; n++) {
        final old = ChallengeCode(
          version: 1,
          bankMajor: 1 + rng.nextInt(maxBankMajor),
          seed: rng.nextInt(maxSeedV1 + 1),
        );
        final parsed = ChallengeCode.parse(old.display);
        expect(parsed, old);
        expect(parsed.version, 1);
        expect(parsed.canonical, old.canonical);
      }
    });

    test('version-1 layout is unchanged: version(4) | major(10) | seed(22) | crc(4)', () {
      final code = ChallengeCode(version: 1, bankMajor: 0x3FF, seed: 0x3FFFFF);
      expect(code.payload ~/ (1 << 36), 1);
      expect((code.payload >> 26) & 0x3FF, 0x3FF);
      expect((code.payload >> 4) & 0x3FFFFF, 0x3FFFFF);
      expect(code.payload & 0xF, crc4(code.data36));
    });

    test('CRC-4 still detects every single-bit error in a version-1 payload', () {
      final rng = Random(2);
      for (var n = 0; n < 200; n++) {
        final code = ChallengeCode(version: 1, bankMajor: 1, seed: rng.nextInt(maxSeedV1 + 1));
        for (var bit = 0; bit < 40; bit++) {
          final bad = code.payload ^ (1 << bit);
          expect(crc4(bad >> 4) == (bad & 0xF), isFalse, reason: 'bit $bit');
        }
      }
    });
  });

  test('version-2 layout is version(4) | major(10) | seed(21) | check(5)', () {
    final code = ChallengeCode(bankMajor: 0x3FF, seed: 0x1FFFFF);
    expect(code.payload ~/ (1 << 36), 2);
    expect((code.payload >> 26) & 0x3FF, 0x3FF);
    expect((code.payload >> 5) & 0x1FFFFF, 0x1FFFFF);
    expect(code.payload & 0x1F, code.checksum);
    expect(code.payload < (1 << 40), isTrue);
  });

  test('round trip for random version-2 codes across the whole range', () {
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
    expect(err('4020000U'), ChallengeCodeError.invalidCharacter);
    expect(err('4020000*'), ChallengeCodeError.invalidCharacter);
    expect(err('6020002P'), ChallengeCodeError.unsupportedVersion);
    for (final e in ChallengeCodeError.values) {
      expect(e.message, isNotEmpty);
    }
    expect(ChallengeCode.tryParse('nope'), isNull);
  });

  test('only formats 1 and 2 can be constructed', () {
    expect(() => ChallengeCode(version: 3, bankMajor: 1, seed: 1), throwsArgumentError);
    expect(() => ChallengeCode(bankMajor: 1, seed: maxSeed + 1), throwsArgumentError);
    expect(ChallengeCode(version: 1, bankMajor: 1, seed: maxSeed + 1).seed, maxSeed + 1);
  });

  group('parseSharedChallenge', () {
    final code = ChallengeCode(bankMajor: 1, seed: 987);

    test('a reply is told apart from an invitation', () {
      final reply = parseChallengeInput(challengeReplyText(code, 640));
      expect((reply.code, reply.claimedScore, reply.isReply), (code, 640, true));
      expect(parseChallengeInput(challengeShareText(code, 640)).isReply, isFalse);
      expect(parseChallengeInput(code.display).isReply, isFalse);
      // The one-line field may drop the line break of a pasted reply.
      final joined = parseChallengeInput(challengeReplyText(code, 640).replaceAll('\n', ''));
      expect((joined.code, joined.claimedScore, joined.isReply), (code, 640, true));
    });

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

    test('a typo inside a pasted message gives the specific error', () {
      final typo = code.canonical.replaceRange(3, 4, code.canonical[3] == 'A' ? 'B' : 'A');
      expect(
        () => parseChallengeInput(
          'I scored 500 on Brain Battle! Beat me: BB-${typo.substring(0, 4)}-${typo.substring(4)}',
        ),
        throwsA(
          isA<ChallengeCodeException>().having(
            (e) => e.error,
            'error',
            ChallengeCodeError.checksum,
          ),
        ),
      );
    });

    test('accepts a pasted version-1 code', () {
      final old = ChallengeCode(version: 1, bankMajor: 1, seed: 123456);
      expect(
        parseSharedChallenge('I scored 9 on Brain Battle! Beat me: ${old.display}')!.code,
        old,
      );
    });

    test('reads a message whose line break was dropped by a one-line field', () {
      final joined = challengeShareText(code, 640).replaceAll('\n', '');
      final shared = parseChallengeInput(joined);
      expect(shared.code, code);
      expect(shared.claimedScore, 640);
    });

    test('a bare code with an extra character is the wrong length', () {
      expect(
        () => parseChallengeInput('${code.display}X'),
        throwsA(
          isA<ChallengeCodeException>().having(
            (e) => e.error,
            'error',
            ChallengeCodeError.wrongLength,
          ),
        ),
      );
    });

    test('returns null when there is no valid code', () {
      expect(parseSharedChallenge('I scored 500, no code here'), isNull);
      expect(parseSharedChallenge(''), isNull);
    });
  });
}
