import 'package:flutter/foundation.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/domain/seat_map.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/cinema/domain/snack.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

/// Lo que el usuario va a comprar: boletos de una función y/o dulcería.
/// Inmutable: cada cambio devuelve un carrito nuevo.
@immutable
class Cart {
  const Cart({this.movie, this.showtime, this.seats = const [], this.snacks = const {}});

  /// Cargo por servicio de cada boleto (la dulcería no lo paga).
  static const serviceFeePerTicket = 12;

  final Movie? movie;
  final Showtime? showtime;

  /// Asientos elegidos, en orden natural (A1, A2, … B1).
  final List<String> seats;

  /// id de producto → cantidad (solo cantidades > 0).
  final Map<String, int> snacks;

  bool get hasShowtime => movie != null && showtime != null;

  bool get hasTickets => hasShowtime && seats.isNotEmpty;

  bool get isEmpty => !hasTickets && snacks.isEmpty;

  int get ticketsSubtotal => hasTickets ? seats.length * showtime!.price : 0;

  int get snackCount => snacks.values.fold(0, (sum, qty) => sum + qty);

  int get snacksSubtotal => snackLines.fold(0, (sum, line) => sum + line.subtotal);

  int get serviceFee => hasTickets ? seats.length * serviceFeePerTicket : 0;

  int get total => ticketsSubtotal + snacksSubtotal + serviceFee;

  int quantityOf(String snackId) => snacks[snackId] ?? 0;

  /// Dulcería como líneas de orden, en el orden del menú.
  List<OrderSnack> get snackLines => [
    for (final snack in SnackCatalog.items)
      if (quantityOf(snack.id) > 0)
        OrderSnack(
          id: snack.id,
          name: snack.name,
          emoji: snack.emoji,
          quantity: quantityOf(snack.id),
          unitPrice: snack.price,
        ),
  ];

  /// Cambiar de función borra los asientos elegidos; la dulcería se queda.
  Cart withShowtime(Movie movie, Showtime showtime) => Cart(
    movie: movie,
    showtime: showtime,
    seats: showtime == this.showtime ? seats : const [],
    snacks: snacks,
  );

  /// Agrega o quita un asiento. Si ya hay [SeatMap.maxSeatsPerOrder], no
  /// agrega más (devuelve el mismo carrito).
  Cart toggleSeat(String seat) {
    if (seats.contains(seat)) return _copy(seats: [for (final s in seats) if (s != seat) s]);
    if (seats.length >= SeatMap.maxSeatsPerOrder) return this;
    return _copy(seats: SeatMap.sorted([...seats, seat]));
  }

  Cart withoutSeats(Iterable<String> remove) {
    final drop = remove.toSet();
    return _copy(seats: [for (final s in seats) if (!drop.contains(s)) s]);
  }

  /// Quita la función y los asientos (queda solo la dulcería).
  Cart withoutTickets() => Cart(snacks: snacks);

  Cart withSnackQuantity(String snackId, int quantity) {
    final updated = {...snacks};
    if (quantity <= 0) {
      updated.remove(snackId);
    } else {
      updated[snackId] = quantity.clamp(1, 20);
    }
    return _copy(snacks: updated);
  }

  Cart _copy({List<String>? seats, Map<String, int>? snacks}) =>
      Cart(movie: movie, showtime: showtime, seats: seats ?? this.seats, snacks: snacks ?? this.snacks);
}
