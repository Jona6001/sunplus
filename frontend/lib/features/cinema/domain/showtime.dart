import 'package:flutter/foundation.dart';
import 'package:sunplus/core/utils/seeded_random.dart';

/// Formato de proyección y precio del boleto (MXN).
enum ShowFormat {
  twoD('2D', 85),
  threeD('3D', 105),
  imax('IMAX', 140);

  const ShowFormat(this.label, this.price);

  final String label;
  final int price;
}

enum ShowLanguage {
  dubbed('Doblada', 'ESP'),
  subtitled('Subtitulada', 'SUB');

  const ShowLanguage(this.label, this.shortLabel);

  final String label;
  final String shortLabel;
}

/// Una función del cine ficticio "SunPlus Cinema".
@immutable
class Showtime {
  const Showtime({
    required this.movieId,
    required this.startsAt,
    required this.format,
    required this.language,
    required this.hall,
  });

  static const cinemaName = 'SunPlus Cinema';
  static const imaxHall = 9;

  final int movieId;

  /// Hora local de inicio.
  final DateTime startsAt;
  final ShowFormat format;
  final ShowLanguage language;
  final int hall;

  /// Identificador estable: el mismo en todos los dispositivos. Es la clave
  /// de los asientos vendidos en Supabase (`seat_reservations.showtime_id`).
  String get id => 'm$movieId-${dateKey(startsAt)}${_two(startsAt.hour)}${_two(startsAt.minute)}-h$hall';

  String get hallLabel => hall == imaxHall ? 'Sala IMAX' : 'Sala $hall';

  int get price => format.price;

  @override
  bool operator ==(Object other) => other is Showtime && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// "20261219" para una fecha local.
String dateKey(DateTime date) => '${date.year}${_two(date.month)}${_two(date.day)}';

String _two(int n) => n.toString().padLeft(2, '0');

/// Cartelera del cine: horarios deterministas por película y día, sin base
/// de datos. Misma película + mismo día = mismas funciones en cualquier
/// dispositivo.
abstract final class ShowtimeGenerator {
  static const daysAhead = 7;

  /// Ya no se venden boletos para funciones que empiezan en menos de esto.
  static const salesCutoff = Duration(minutes: 10);

  static const _slots = [
    (11, 0), (12, 20), (13, 40), (15, 0), (16, 30), //
    (17, 50), (19, 10), (20, 30), (21, 50), (22, 40),
  ];

  /// Hoy y los siguientes días con funciones.
  static List<DateTime> days(DateTime now) => [
    for (var i = 0; i < daysAhead; i++) DateTime(now.year, now.month, now.day + i),
  ];

  /// Funciones de [movieId] en [day] que todavía se pueden comprar.
  static List<Showtime> forDay(int movieId, DateTime day, {required DateTime now}) {
    final all = _generate(movieId, DateTime(day.year, day.month, day.day));
    final cutoff = now.add(salesCutoff);
    return all.where((s) => s.startsAt.isAfter(cutoff)).toList();
  }

  /// Todas las funciones del día (también las que ya pasaron). La secuencia
  /// aleatoria no depende de la hora actual, así que es reproducible.
  static List<Showtime> _generate(int movieId, DateTime day) {
    final random = SeededRandom.fromString('$movieId|${dateKey(day)}');
    final count = 4 + random.nextInt(3); // 4 a 6 funciones
    final picked = <int>{};
    while (picked.length < count) {
      picked.add(random.nextInt(_slots.length));
    }

    return [
      for (final index in picked.toList()..sort())
        _showtime(movieId, day, _slots[index], random),
    ];
  }

  static Showtime _showtime(int movieId, DateTime day, (int, int) slot, SeededRandom random) {
    final roll = random.nextInt(100);
    final format = roll < 60 ? ShowFormat.twoD : (roll < 82 ? ShowFormat.threeD : ShowFormat.imax);
    final language = random.nextInt(10) < 6 ? ShowLanguage.dubbed : ShowLanguage.subtitled;
    final hall = format == ShowFormat.imax ? Showtime.imaxHall : 1 + random.nextInt(8);
    final (hour, minute) = slot;
    return Showtime(
      movieId: movieId,
      startsAt: DateTime(day.year, day.month, day.day, hour, minute),
      format: format,
      language: language,
      hall: hall,
    );
  }
}
