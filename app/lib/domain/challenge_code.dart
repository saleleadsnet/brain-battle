/// Offline friend-challenge codes (GDD §8.1).
///
/// A code is a 40-bit payload written as 8 Crockford base32 characters and
/// shown as `BB-XXXX-XXXX`:
///
/// ```
/// bits 39–36  format version (4 bits)
/// bits 35–26  practice bank major version (10 bits)
/// bits 25–4   seed (22 bits)
/// bits 3–0    checksum: CRC-4 (x⁴ + x + 1) of bits 39–4 (4 bits)
/// ```
///
/// Pure Dart and integer-only, so the Phase 3 TypeScript port gives the same
/// results (shared vectors in `shared-test-vectors/challenge_codes_v1.json`).
/// A code carries no score: the creator's score travels in the share text
/// and is always shown as unverified.
library;

import 'dart:math';

/// Current code format. Bump when the bit layout or selection changes.
const int challengeFormatVersion = 1;

const int maxBankMajor = 0x3FF; // 10 bits
const int maxSeed = 0x3FFFFF; // 22 bits

/// Crockford base32 alphabet (no I, L, O, U).
const String crockfordAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Why a typed code was rejected.
enum ChallengeCodeError {
  empty('Enter a challenge code.'),
  wrongLength('A challenge code has 8 letters and digits, like BB-7K4Q-X9MD.'),
  invalidCharacter('That code has a character that is not used in challenge codes.'),
  checksum('That code doesn\'t look right. Check for a typo.'),
  unsupportedVersion(
    'This code was made by a newer version of Brain Battle. Update the app to play it.',
  );

  const ChallengeCodeError(this.message);

  /// Text shown to the player.
  final String message;
}

class ChallengeCodeException implements Exception {
  const ChallengeCodeException(this.error);
  final ChallengeCodeError error;

  @override
  String toString() => 'ChallengeCodeException(${error.name})';
}

/// A decoded, checksum-valid challenge code.
class ChallengeCode {
  ChallengeCode({
    required this.bankMajor,
    required this.seed,
    this.version = challengeFormatVersion,
  }) {
    if (version < 0 || version > 15) throw ArgumentError.value(version, 'version');
    if (bankMajor < 0 || bankMajor > maxBankMajor) {
      throw ArgumentError.value(bankMajor, 'bankMajor', 'must fit in 10 bits');
    }
    if (seed < 0 || seed > maxSeed) throw ArgumentError.value(seed, 'seed', 'must fit in 22 bits');
  }

  /// A new code with a random seed for [bankMajor].
  factory ChallengeCode.random(int bankMajor, [Random? random]) =>
      ChallengeCode(bankMajor: bankMajor, seed: (random ?? Random.secure()).nextInt(maxSeed + 1));

  final int version;
  final int bankMajor;
  final int seed;

  /// The 36 data bits (version, major, seed).
  int get data36 => (version << 32) | (bankMajor << 22) | seed;

  int get checksum => crc4(data36);

  /// The full 40-bit payload.
  int get payload => data36 * 16 + checksum;

  /// The 8 canonical characters, e.g. `7K4QX9MD`.
  String get canonical {
    final chars = List.filled(8, '');
    var v = payload;
    for (var i = 7; i >= 0; i--) {
      chars[i] = crockfordAlphabet[v % 32];
      v ~/= 32;
    }
    return chars.join();
  }

  /// Display form, e.g. `BB-7K4Q-X9MD`.
  String get display => 'BB-${canonical.substring(0, 4)}-${canonical.substring(4)}';

  /// Parses user input: case-insensitive, ignores spaces and hyphens and an
  /// optional `BB` prefix, reads I/L as 1 and O as 0 (Crockford). Throws
  /// [ChallengeCodeException] with the reason.
  static ChallengeCode parse(String input) {
    var s = input.toUpperCase().replaceAll(RegExp(r'[\s\-_]'), '');
    if (s.isEmpty) throw const ChallengeCodeException(ChallengeCodeError.empty);
    if (s.length == 10 && s.startsWith('BB')) s = s.substring(2);
    if (s.length != 8) throw const ChallengeCodeException(ChallengeCodeError.wrongLength);
    var v = 0;
    for (final ch in s.split('')) {
      final normalized = switch (ch) {
        'I' || 'L' => '1',
        'O' => '0',
        _ => ch,
      };
      final digit = crockfordAlphabet.indexOf(normalized);
      if (digit < 0) throw const ChallengeCodeException(ChallengeCodeError.invalidCharacter);
      v = v * 32 + digit;
    }
    final data = v ~/ 16;
    if (crc4(data) != v % 16) throw const ChallengeCodeException(ChallengeCodeError.checksum);
    final version = data >> 32;
    if (version != challengeFormatVersion) {
      throw const ChallengeCodeException(ChallengeCodeError.unsupportedVersion);
    }
    return ChallengeCode(
      version: version,
      bankMajor: (data >> 22) & maxBankMajor,
      seed: data & maxSeed,
    );
  }

  /// Like [parse] but returns null for invalid input.
  static ChallengeCode? tryParse(String input) {
    try {
      return parse(input);
    } on ChallengeCodeException {
      return null;
    }
  }

  @override
  bool operator ==(Object other) => other is ChallengeCode && other.payload == payload;

  @override
  int get hashCode => payload.hashCode;

  @override
  String toString() => display;
}

/// CRC-4 with polynomial x⁴ + x + 1 (CRC-4-ITU, init 0, no reflection) over
/// the 36 low bits of [data36], most significant bit first.
int crc4(int data36) {
  var reg = 0;
  for (var i = 35; i >= 0; i--) {
    final bit = (data36 >> i) & 1;
    final top = (reg >> 3) & 1;
    reg = (reg << 1) & 0xF;
    if (top ^ bit == 1) reg ^= 0x3;
  }
  return reg;
}

/// What a shared message contained: a code and, if present, the creator's
/// claimed score (unverified).
class SharedChallenge {
  const SharedChallenge({required this.code, this.claimedScore});
  final ChallengeCode code;
  final int? claimedScore;
}

/// Finds a challenge code (and "scored N") in pasted share text, e.g.
/// "I scored 812 on Brain Battle! Beat me: BB-7K4Q-X9MD". Returns null if
/// no valid code is found. A score outside 0–1000 is ignored.
SharedChallenge? parseSharedChallenge(String text) {
  final codeMatch = RegExp(
    r'BB[-\s]?([0-9A-Za-z]{4})[-\s]?([0-9A-Za-z]{4})',
    caseSensitive: false,
  ).firstMatch(text);
  final code = codeMatch == null
      ? ChallengeCode.tryParse(text.trim())
      : ChallengeCode.tryParse('${codeMatch.group(1)}${codeMatch.group(2)}');
  if (code == null) return null;
  final scoreMatch = RegExp(r'scored\s+(\d{1,4})\b', caseSensitive: false).firstMatch(text);
  final score = scoreMatch == null ? null : int.parse(scoreMatch.group(1)!);
  return SharedChallenge(code: code, claimedScore: score != null && score <= 1000 ? score : null);
}

/// The share text for a challenge (GDD §8.1). The score is the creator's own
/// offline result, labelled unverified on the receiving side.
String challengeShareText(ChallengeCode code, int score) =>
    'I scored $score on Brain Battle! Beat me: ${code.display}\n'
    'Open Brain Battle → Challenge a friend → Enter code.';
