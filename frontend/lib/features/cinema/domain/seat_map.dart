import 'package:sunplus/core/utils/seeded_random.dart';

/// Sala de 10 filas (A–J, la A junto a la pantalla) × 12 asientos, con
/// pasillos después de los asientos 3 y 9.
abstract final class SeatMap {
  static const rows = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I', 'J'];
  static const seatsPerRow = 12;

  /// Después de estos números de asiento hay pasillo.
  static const aisleAfter = {3, 9};

  /// Lugares para silla de ruedas (se pueden comprar como cualquier otro).
  static const accessible = {'A1', 'A2', 'A11', 'A12'};

  static const maxSeatsPerOrder = 8;

  static String code(String row, int number) => '$row$number';

  static final List<String> allSeats = [
    for (final row in rows)
      for (var n = 1; n <= seatsPerRow; n++) code(row, n),
  ];

  static bool isValid(String seat) => allSeats.contains(seat);

  /// Asientos "vendidos en taquilla" (ficticios) para que la sala no se vea
  /// vacía. Deterministas por función: todos ven los mismos. Se suman a los
  /// asientos realmente vendidos en Supabase.
  static Set<String> houseOccupied(String showtimeId) {
    final random = SeededRandom.fromString('seats|$showtimeId');
    final fraction = 0.12 + random.nextInt(30) / 100; // entre 12% y 41%
    return {
      for (final seat in allSeats)
        if (random.nextDouble() < fraction) seat,
    };
  }

  /// Orden natural: A1, A2, … A10, B1 (no "A10" antes que "A2").
  static int compare(String a, String b) {
    final byRow = a.substring(0, 1).compareTo(b.substring(0, 1));
    if (byRow != 0) return byRow;
    return int.parse(a.substring(1)).compareTo(int.parse(b.substring(1)));
  }

  static List<String> sorted(Iterable<String> seats) => seats.toList()..sort(compare);
}
