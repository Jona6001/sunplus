/// Generador pseudoaleatorio con semilla (Park–Miller).
///
/// Da exactamente la misma secuencia en Android, iOS y web. `dart:math`
/// `Random(seed)` y `String.hashCode` no garantizan eso, y aquí importa:
/// todos los dispositivos deben ver las mismas funciones y la misma sala.
/// Todas las operaciones caben en 2^53, así que también es exacto en web.
class SeededRandom {
  SeededRandom(int seed) : _state = _normalize(seed);

  SeededRandom.fromString(String text) : this(stableHash(text));

  static const _modulus = 2147483647; // 2^31 − 1
  static const _multiplier = 48271;

  int _state;

  static int _normalize(int seed) {
    final s = seed.abs() % _modulus;
    return s == 0 ? 1 : s;
  }

  int _next() => _state = (_state * _multiplier) % _modulus;

  /// Entero en [0, max).
  int nextInt(int max) {
    assert(max > 0);
    return _next() % max;
  }

  /// Número en [0, 1).
  double nextDouble() => (_next() - 1) / _modulus;
}

/// Hash de texto estable entre plataformas (no usar `String.hashCode`).
int stableHash(String text) {
  var hash = 7;
  for (final unit in text.codeUnits) {
    hash = (hash * 31 + unit) % SeededRandom._modulus;
  }
  return hash;
}
