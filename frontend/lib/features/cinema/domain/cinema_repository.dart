import 'package:sunplus/core/network/api_exception.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

/// Compras del cine (boletos y dulcería).
abstract interface class CinemaRepository {
  /// Asientos ya vendidos de una función (solo los reales, sin los de relleno).
  Future<Set<String>> takenSeats(String showtimeId);

  /// Confirma la compra (pago simulado). Lanza [PurchaseException].
  Future<Order> placeOrder(Cart cart);

  /// Compras del usuario con sesión, de la más reciente a la más vieja.
  Future<List<Order>> myOrders();
}

class PurchaseException implements Exception, UserFacingError {
  const PurchaseException(this.message, {this.seatsTaken = false});

  @override
  final String message;

  /// Alguien compró uno de los asientos mientras el usuario elegía.
  final bool seatsTaken;

  @override
  String toString() => message;
}

/// ¿La película está en cartelera? Está en la lista "En cines" de TMDB o se
/// estrenó en los últimos 60 días.
bool isInTheaters(Movie movie, Set<int> nowPlayingIds, {required DateTime now}) {
  if (nowPlayingIds.contains(movie.id)) return true;
  final release = movie.releaseDate;
  if (release == null) return false;
  return !release.isAfter(now) && now.difference(release).inDays <= 60;
}
