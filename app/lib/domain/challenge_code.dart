/// Offline friend-challenge codes (GDD §8.1).
///
/// A code is a 40-bit payload written as 8 Crockford base32 characters and
/// shown as `BB-XXXX-XXXX`. The first 4 bits are the format version, so the
/// parser can tell formats apart.
///
/// **Version 2** (current; every new code, DECISIONS D-47):
/// ```
/// bits 39–36  format version = 2 (4 bits)
/// bits 35–26  practice bank major version (10 bits)
/// bits 25–5   seed (21 bits)
/// bits 4–0    check character (5 bits = the 8th character)
/// ```
/// The check character makes `Σ α^(i+1) · c_i = 0` over GF(32) (α = 2,
/// x⁵ + x² + 1) for the 8 character values `c_0..c_7`. Every weight is
/// different and non-zero, so **any single-character substitution and any
/// swap of two different characters** inside a version-2 code breaks the
/// sum. Generated codes are also chosen so that no single typo or adjacent
/// swap turns them into a valid code of another version ([isTypoSafe]).
///
/// **Version 1** (Phase 2 launch format, still accepted; never generated):
/// ```
/// bits 39–36  format version = 1, bits 35–26 major, bits 25–4 seed (22 bits),
/// bits 3–0    CRC-4 (x⁴ + x + 1, init 0, MSB first) of bits 39–4
/// ```
/// A version-1 code keeps selecting exactly the same five puzzles.
///
/// Pure Dart and integer-only, so the Phase 3 TypeScript port gives the same
/// results (shared vectors in `shared-test-vectors/challenge_codes_v*.json`).
/// A code carries no score: the creator's score travels in the share text
/// and is always shown as unverified.
library;

import 'dart:math';

/// Format used for new codes.
const int challengeFormatVersion = 2;

/// Older format that is still accepted (never generated).
const int legacyChallengeFormatVersion = 1;

const int maxBankMajor = 0x3FF; // 10 bits

/// Largest seed of a version-2 code (21 bits).
const int maxSeed = 0x1FFFFF;

/// Largest seed of a version-1 code (22 bits).
const int maxSeedV1 = 0x3FFFFF;

/// Largest seed for [version].
int maxSeedFor(int version) => version == 1 ? maxSeedV1 : maxSeed;

/// Crockford base32 alphabet (no I, L, O, U).
const String crockfordAlphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

/// Why a typed code was rejected.
enum ChallengeCodeError {
  empty('Enter a challenge code.'),
  wrongLength('A challenge code has 8 letters and digits, like BB-7K4Q-X9MD.'),
  invalidCharacter('That code has a character that is not used in challenge codes.'),
  checksum('That code doesn\'t look right. Check for a typo.'),
  unsupportedVersion(
    'That code doesn\'t look right. Check for a typo. If it is correct, it was made by a '
    'newer version of Brain Battle: update the app to play it.',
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

/// A decoded, check-valid challenge code.
class ChallengeCode {
  ChallengeCode({
    required this.bankMajor,
    required this.seed,
    this.version = challengeFormatVersion,
  }) {
    if (version != 1 && version != 2) {
      throw ArgumentError.value(version, 'version', 'only formats 1 and 2 exist');
    }
    if (bankMajor < 0 || bankMajor > maxBankMajor) {
      throw ArgumentError.value(bankMajor, 'bankMajor', 'must fit in 10 bits');
    }
    if (seed < 0 || seed > maxSeedFor(version)) {
      throw ArgumentError.value(seed, 'seed', 'out of range for format $version');
    }
  }

  /// A new version-2 code for [bankMajor] with a random seed. Seeds are
  /// redrawn until the code is [isTypoSafe] (about 1 in 9 draws is
  /// rejected), so a single typo can never open a different challenge.
  factory ChallengeCode.random(int bankMajor, [Random? random]) {
    final rng = random ?? Random.secure();
    while (true) {
      final code = ChallengeCode(bankMajor: bankMajor, seed: rng.nextInt(maxSeed + 1));
      if (code.isTypoSafe) return code;
    }
  }

  final int version;
  final int bankMajor;
  final int seed;

  /// Version 1: the 36 data bits (version, major, seed).
  int get data36 => (version << 32) | (bankMajor << 22) | seed;

  /// Version 2: the 35 data bits (version, major, seed).
  int get data35 => (version << 31) | (bankMajor << 21) | seed;

  /// The check value: CRC-4 (version 1) or the check character (version 2).
  int get checksum => version == 1 ? crc4(data36) : gf32CheckCharacter(data35);

  /// The full 40-bit payload.
  int get payload => version == 1 ? data36 * 16 + checksum : data35 * 32 + checksum;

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

  /// True if no single-character substitution and no swap of two adjacent
  /// characters of [canonical] is a valid code of any version.
  bool get isTypoSafe {
    final c = canonical;
    for (var i = 0; i < 8; i++) {
      for (final ch in crockfordAlphabet.split('')) {
        if (ch == c[i]) continue;
        if (tryParse(c.replaceRange(i, i + 1, ch)) != null) return false;
      }
      if (i < 7 && c[i] != c[i + 1]) {
        final swapped = c.substring(0, i) + c[i + 1] + c[i] + c.substring(i + 2);
        if (tryParse(swapped) != null) return false;
      }
    }
    return true;
  }

  /// Parses user input: case-insensitive, ignores spaces, hyphens and
  /// underscores and an optional `BB` prefix, reads I/L as 1 and O as 0
  /// (Crockford). Accepts version 2 and version 1 codes. Throws
  /// [ChallengeCodeException] with the reason.
  static ChallengeCode parse(String input) {
    var s = input.toUpperCase().replaceAll(RegExp(r'[\s\-_]'), '');
    if (s.isEmpty) throw const ChallengeCodeException(ChallengeCodeError.empty);
    if (s.length == 10 && s.startsWith('BB')) s = s.substring(2);
    if (s.length != 8) throw const ChallengeCodeException(ChallengeCodeError.wrongLength);
    final digits = <int>[];
    for (final ch in s.split('')) {
      final normalized = switch (ch) {
        'I' || 'L' => '1',
        'O' => '0',
        _ => ch,
      };
      final digit = crockfordAlphabet.indexOf(normalized);
      if (digit < 0) throw const ChallengeCodeException(ChallengeCodeError.invalidCharacter);
      digits.add(digit);
    }
    final v = digits.fold(0, (acc, d) => acc * 32 + d);
    final version = v >> 36;
    switch (version) {
      case 2:
        if (gf32Syndrome(digits) != 0) {
          throw const ChallengeCodeException(ChallengeCodeError.checksum);
        }
        final data = v ~/ 32;
        return ChallengeCode(
          version: 2,
          bankMajor: (data >> 21) & maxBankMajor,
          seed: data & maxSeed,
        );
      case 1:
        final data = v ~/ 16;
        if (crc4(data) != v % 16) throw const ChallengeCodeException(ChallengeCodeError.checksum);
        return ChallengeCode(
          version: 1,
          bankMajor: (data >> 22) & maxBankMajor,
          seed: data & maxSeedV1,
        );
      default:
        throw const ChallengeCodeException(ChallengeCodeError.unsupportedVersion);
    }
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

/// GF(32) multiplication with the primitive polynomial x⁵ + x² + 1.
int gf32Mul(int a, int b) {
  var r = 0;
  var x = a;
  var y = b;
  while (y > 0) {
    if (y & 1 == 1) r ^= x;
    y >>= 1;
    x <<= 1;
    if (x & 0x20 != 0) x ^= 0x25;
  }
  return r;
}

/// α^n in GF(32) with α = 2.
int gf32Pow(int n) {
  var r = 1;
  for (var i = 0; i < n % 31; i++) {
    r = gf32Mul(r, 2);
  }
  return r;
}

/// `Σ α^(i+1) · c_i` over the 8 character values; 0 for a valid version-2 code.
int gf32Syndrome(List<int> chars) {
  var s = 0;
  for (var i = 0; i < chars.length; i++) {
    s ^= gf32Mul(gf32Pow(i + 1), chars[i]);
  }
  return s;
}

/// The version-2 check character for the 35 data bits (7 characters).
int gf32CheckCharacter(int data35) {
  final chars = [for (var i = 6; i >= 0; i--) (data35 >> (5 * i)) & 31];
  // c_7 · α^8 = Σ_{i<7} α^(i+1) · c_i  →  c_7 = that sum · α^(31-8).
  return gf32Mul(gf32Syndrome(chars), gf32Pow(31 - 8));
}

/// What a shared message contained: a code and, if present, the creator's
/// claimed score (unverified).
class SharedChallenge {
  const SharedChallenge({required this.code, this.claimedScore, this.isReply = false});
  final ChallengeCode code;
  final int? claimedScore;

  /// The message is [challengeReplyText]: a friend's result sent back to the
  /// creator, not the creator's own invitation.
  final bool isReply;
}

/// Reads what a player typed or pasted: either a bare code or a whole share
/// message such as "I scored 812 on Brain Battle! Beat me: BB-7K4Q-X9MD".
/// When the message contains something shaped like a code, that part is
/// parsed, so a typo there gets the specific error (not "wrong length").
/// A claimed score outside 0–1000 is ignored. Throws [ChallengeCodeException].
SharedChallenge parseChallengeInput(String text) {
  const shape = r'BB[-\s_]?([0-9A-Za-z]{4})[-\s_]?([0-9A-Za-z]{4})';
  final trimmed = text.trim();
  var codeMatch = RegExp('$shape(?![0-9A-Za-z])', caseSensitive: false).firstMatch(text);
  // A single-line text field drops the line break of a pasted message, so
  // the code may run straight into the next word ("…YK9DOpen Brain…"). In a
  // message (text with spaces) accept that; a bare code with an extra
  // character still gets "wrong length".
  if (codeMatch == null && trimmed.contains(RegExp(r'\s'))) {
    codeMatch = RegExp(shape, caseSensitive: false).firstMatch(text);
  }
  final code = codeMatch == null
      ? ChallengeCode.parse(trimmed)
      : ChallengeCode.parse('${codeMatch.group(1)}${codeMatch.group(2)}');
  final scoreMatch = RegExp(r'scored\s+(\d{1,4})\b', caseSensitive: false).firstMatch(text);
  final score = scoreMatch == null ? null : int.parse(scoreMatch.group(1)!);
  return SharedChallenge(
    code: code,
    claimedScore: score != null && score <= 1000 ? score : null,
    isReply: text.toLowerCase().contains(_replyPhrase.toLowerCase()),
  );
}

/// Like [parseChallengeInput] but returns null when no valid code is found.
SharedChallenge? parseSharedChallenge(String text) {
  try {
    return parseChallengeInput(text);
  } on ChallengeCodeException {
    return null;
  }
}

/// The share text for a challenge (GDD §8.1). The score is the creator's own
/// offline result, labelled unverified on the receiving side.
String challengeShareText(ChallengeCode code, int score) =>
    'I scored $score on Brain Battle! Beat me: ${code.display}\n'
    'Open Brain Battle → Challenge a friend → Enter code.';

const _replyPhrase = 'on your Brain Battle challenge';

/// The text a player sends back after playing a friend's challenge. Worded
/// differently from [challengeShareText] so the creator's app can tell a
/// friend's score from the creator's own message.
String challengeReplyText(ChallengeCode code, int score) =>
    'I scored $score $_replyPhrase ${code.display}!\n'
    'Open Brain Battle → Challenge a friend → Enter code.';
