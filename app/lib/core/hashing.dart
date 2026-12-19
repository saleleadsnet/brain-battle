import 'dart:convert';

/// Deterministic hashing and pseudo-random helpers.
///
/// Every function here uses 32-bit unsigned integer arithmetic only, so the
/// same inputs give the same outputs in Dart and in the TypeScript backend
/// planned for Phase 3 (`Math.imul` / `>>> 0`). Shared vectors live in
/// `shared-test-vectors/`.

const int _mask32 = 0xFFFFFFFF;

/// FNV-1a 32-bit hash of the UTF-8 bytes of [input].
int fnv1a32(String input) {
  var hash = 0x811C9DC5;
  for (final byte in utf8.encode(input)) {
    hash ^= byte;
    hash = imul32(hash, 0x01000193);
  }
  return hash;
}

/// 32-bit integer multiply with wrap-around, equivalent to JavaScript's
/// `Math.imul(a, b) >>> 0`. Splits into 16-bit halves so no intermediate
/// value exceeds 53 bits.
int imul32(int a, int b) {
  a &= _mask32;
  b &= _mask32;
  final aHi = (a >> 16) & 0xFFFF;
  final aLo = a & 0xFFFF;
  final bHi = (b >> 16) & 0xFFFF;
  final bLo = b & 0xFFFF;
  final lo = aLo * bLo;
  final mid = ((aHi * bLo + aLo * bHi) << 16) & _mask32;
  return (lo + mid) & _mask32;
}

/// Mulberry32 pseudo-random generator (public domain), 32-bit outputs.
class Mulberry32 {
  Mulberry32(int seed) : _state = seed & _mask32;

  int _state;

  /// Next unsigned 32-bit value.
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask32;
    var t = _state;
    t = imul32(t ^ (t >> 15), t | 1);
    t = ((t + imul32(t ^ (t >> 7), t | 61)) & _mask32) ^ t;
    return (t ^ (t >> 14)) & _mask32;
  }

  /// Next integer in `[0, max)`. Uses modulo; the bias is irrelevant for the
  /// small ranges used here and keeps the algorithm trivial to port.
  int nextInt(int max) {
    if (max <= 0) throw ArgumentError.value(max, 'max', 'must be > 0');
    return nextUint32() % max;
  }
}

/// Fisher–Yates shuffle driven by [Mulberry32] seeded with [seed].
/// Returns a new list; [items] is not modified.
List<T> deterministicShuffle<T>(List<T> items, int seed) {
  final result = List<T>.of(items);
  final rng = Mulberry32(seed);
  for (var i = result.length - 1; i > 0; i--) {
    final j = rng.nextInt(i + 1);
    final tmp = result[i];
    result[i] = result[j];
    result[j] = tmp;
  }
  return result;
}
