import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/utils/seeded_random.dart';
import 'package:sunplus/features/cinema/data/supabase_cinema_repository.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/cinema_repository.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/domain/seat_map.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/cinema/domain/snack.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

const movie = Movie(id: 550, title: 'El club de la pelea', posterUrl: 'https://image.tmdb.org/t/p/w500/p.jpg');

Showtime show({int hall = 4, ShowFormat format = ShowFormat.twoD, int hour = 19}) => Showtime(
  movieId: movie.id,
  startsAt: DateTime(2026, 12, 19, hour, 10),
  format: format,
  language: ShowLanguage.dubbed,
  hall: hall,
);

void main() {
  setUpAll(() => initializeDateFormatting('es'));

  group('SeededRandom', () {
    test('misma semilla, misma secuencia (igual en web y Android)', () {
      final a = SeededRandom.fromString('m550|20261219');
      final b = SeededRandom.fromString('m550|20261219');
      expect([for (var i = 0; i < 20; i++) a.nextInt(1000)], [for (var i = 0; i < 20; i++) b.nextInt(1000)]);
    });

    test('valores fijos conocidos (si cambian, cambian las funciones de todos)', () {
      expect(stableHash('sunplus'), stableHash('sunplus'));
      expect(stableHash('abc'), (((7 * 31 + 97) * 31 + 98) * 31 + 99) % 2147483647);
      final random = SeededRandom(42);
      final values = [for (var i = 0; i < 1000; i++) random.nextDouble()];
      expect(values.every((v) => v >= 0 && v < 1), isTrue);
    });
  });

  group('ShowtimeGenerator', () {
    final day = DateTime(2026, 12, 19);
    final morning = DateTime(2026, 12, 19, 8);

    test('es determinista: mismas funciones para la misma película y día', () {
      final a = ShowtimeGenerator.forDay(550, day, now: morning);
      final b = ShowtimeGenerator.forDay(550, day, now: morning);
      expect(a.map((s) => s.id), b.map((s) => s.id));
      expect(a.length, inInclusiveRange(4, 6));
    });

    test('la hora actual solo filtra, no cambia los horarios', () {
      final all = ShowtimeGenerator.forDay(550, day, now: morning);
      final evening = ShowtimeGenerator.forDay(550, day, now: DateTime(2026, 12, 19, 18));
      expect(evening.every((s) => all.contains(s)), isTrue);
      expect(evening.every((s) => s.startsAt.isAfter(DateTime(2026, 12, 19, 18, 10))), isTrue);
    });

    test('las funciones van en orden y el IMAX usa su propia sala', () {
      for (var id = 1; id < 40; id++) {
        final shows = ShowtimeGenerator.forDay(id, day, now: morning);
        final times = shows.map((s) => s.startsAt).toList();
        expect(times, [...times]..sort());
        for (final s in shows) {
          if (s.format == ShowFormat.imax) {
            expect(s.hall, Showtime.imaxHall);
          } else {
            expect(s.hall, inInclusiveRange(1, 8));
          }
        }
      }
    });

    test('días: hoy y los siguientes 6', () {
      final days = ShowtimeGenerator.days(DateTime(2026, 12, 30, 15));
      expect(days, hasLength(7));
      expect(days.first, DateTime(2026, 12, 30));
      expect(days.last, DateTime(2027, 1, 5));
    });

    test('id estable con película, fecha, hora y sala', () {
      expect(show().id, 'm550-202612191910-h4');
      expect(show(hall: Showtime.imaxHall, format: ShowFormat.imax).hallLabel, 'Sala IMAX');
    });
  });

  group('SeatMap', () {
    test('120 asientos de A1 a J12 en orden natural', () {
      expect(SeatMap.allSeats, hasLength(120));
      expect(SeatMap.allSeats.first, 'A1');
      expect(SeatMap.allSeats.last, 'J12');
      expect(SeatMap.sorted(['B1', 'A10', 'A2']), ['A2', 'A10', 'B1']);
    });

    test('ocupación de relleno determinista y razonable', () {
      final a = SeatMap.houseOccupied('m550-202612191910-h4');
      expect(SeatMap.houseOccupied('m550-202612191910-h4'), a);
      expect(a.length, inInclusiveRange(5, 70));
      expect(a.every(SeatMap.isValid), isTrue);
    });
  });

  group('Cart', () {
    test('totales: boletos + dulcería + cargo por servicio', () {
      final cart = const Cart()
          .withShowtime(movie, show())
          .toggleSeat('F7')
          .toggleSeat('F8')
          .withSnackQuantity('combo-sol', 1)
          .withSnackQuantity('water', 2);

      expect(cart.seats, ['F7', 'F8']);
      expect(cart.ticketsSubtotal, 2 * ShowFormat.twoD.price);
      expect(cart.snacksSubtotal, 199 + 2 * 35);
      expect(cart.serviceFee, 2 * Cart.serviceFeePerTicket);
      expect(cart.total, 170 + 269 + 24);
      expect(cart.snackCount, 3);
      expect(cart.snackLines.map((l) => l.id), ['combo-sol', 'water']);
    });

    test('máximo de asientos y quitar un asiento', () {
      var cart = const Cart().withShowtime(movie, show());
      for (var n = 1; n <= SeatMap.maxSeatsPerOrder + 2; n++) {
        cart = cart.toggleSeat('E$n');
      }
      expect(cart.seats, hasLength(SeatMap.maxSeatsPerOrder));
      expect(identical(cart.toggleSeat('J1'), cart), isTrue, reason: 'lleno: no agrega');
      expect(cart.toggleSeat('E1').seats, isNot(contains('E1')));
    });

    test('cambiar de función borra asientos pero no la dulcería', () {
      final cart = const Cart().withShowtime(movie, show()).toggleSeat('A1').withSnackQuantity('nachos', 1);
      final other = cart.withShowtime(movie, show(hall: 2));
      expect(other.seats, isEmpty);
      expect(other.quantityOf('nachos'), 1);
      expect(cart.withShowtime(movie, show()).seats, ['A1'], reason: 'misma función conserva asientos');
    });

    test('solo dulcería: sin cargo por servicio; cantidad 0 quita el producto', () {
      final cart = const Cart().withSnackQuantity('hotdog', 2);
      expect(cart.hasTickets, isFalse);
      expect(cart.serviceFee, 0);
      expect(cart.total, 158);
      expect(cart.withSnackQuantity('hotdog', 0).isEmpty, isTrue);
    });

    test('parámetros de place_order', () {
      final tickets = const Cart().withShowtime(movie, show()).toggleSeat('C3').withSnackQuantity('soda-l', 1);
      final params = SupabaseCinemaRepository.orderParams(tickets);
      expect(params['p_showtime_id'], 'm550-202612191910-h4');
      expect(params['p_seats'], ['C3']);
      expect(params['p_total'], 85 + 65 + 12);
      expect(params['p_snacks'], [
        {'id': 'soda-l', 'name': 'Refresco grande', 'quantity': 1, 'unitPrice': 65},
      ]);

      final snacksOnly = SupabaseCinemaRepository.orderParams(const Cart().withSnackQuantity('water', 1));
      expect(snacksOnly['p_showtime_id'], isNull);
      expect(snacksOnly['p_seats'], isEmpty);
    });
  });

  test('Order.fromJson lee la fila de Supabase', () {
    final order = Order.fromJson({
      'id': 'uuid',
      'code': 'SP-7K2Q9M',
      'created_at': '2026-12-13T20:00:00+00:00',
      'movie_id': 550,
      'movie_title': 'El club de la pelea',
      'showtime_id': 'm550-202612191910-h4',
      'starts_at': '2026-12-20T01:10:00+00:00',
      'format': '2D',
      'hall': 'Sala 4',
      'seats': ['F10', 'F9'],
      'ticket_unit_price': 85,
      'snacks': [
        // Las órdenes anteriores guardaban un emoji: se ignora.
        {'id': 'water', 'name': 'Agua natural', 'emoji': '💧', 'quantity': 2, 'unitPrice': 35},
      ],
      'service_fee': 24,
      'total': 264,
    });

    expect(order.seats, ['F9', 'F10']);
    expect(order.hasTickets, isTrue);
    expect(order.ticketsSubtotal, 170);
    expect(order.snacksSubtotal, 70);
    expect(order.qrData, 'SUNPLUS:SP-7K2Q9M');
    expect(order.isPast(order.startsAt!.add(const Duration(hours: 4))), isTrue);
    expect(order.isPast(order.startsAt!), isFalse);
  });

  test('isInTheaters: lista "En cines" o estreno reciente', () {
    final now = DateTime(2026, 12, 13);
    expect(isInTheaters(movie, {550}, now: now), isTrue);
    expect(isInTheaters(Movie(id: 1, title: 'x', releaseDate: DateTime(2026, 11, 20)), {}, now: now), isTrue);
    expect(isInTheaters(Movie(id: 1, title: 'x', releaseDate: DateTime(2025, 1, 1)), {}, now: now), isFalse);
    expect(isInTheaters(Movie(id: 1, title: 'x', releaseDate: DateTime(2027, 1, 1)), {}, now: now), isFalse);
    expect(isInTheaters(const Movie(id: 1, title: 'x'), {}, now: now), isFalse);
  });

  test('formatos de dinero y día', () {
    expect(formatMoney(1234), r'$1,234');
    final now = DateTime(2026, 12, 13, 10);
    expect(formatDayLabel(DateTime(2026, 12, 13, 20), now: now), 'Hoy');
    expect(formatDayLabel(DateTime(2026, 12, 14), now: now), 'Mañana');
    expect(formatDayLabel(DateTime(2026, 12, 19), now: now), contains('19'));
  });

  test('cada producto del menú tiene su propio ícono asignado', () {
    for (final snack in SnackCatalog.items) {
      expect(snackIcons.containsKey(snack.id), isTrue, reason: snack.id);
    }
    expect(snackIcon('producto-retirado'), snackShopIcon);
  });
}
