import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/cinema_repository.dart';
import 'package:sunplus/features/cinema/domain/order.dart';

/// Compras en Supabase: funciones RPC `taken_seats` y `place_order`
/// (ver `supabase/schema.sql`) y la tabla `orders`.
class SupabaseCinemaRepository implements CinemaRepository {
  SupabaseCinemaRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<Set<String>> takenSeats(String showtimeId) => guardSupabase(() async {
    final result = await _client.rpc<dynamic>('taken_seats', params: {'p_showtime_id': showtimeId});
    return result is List ? result.whereType<String>().toSet() : <String>{};
  }, fallback: 'No se pudieron cargar los asientos.');

  @override
  Future<Order> placeOrder(Cart cart) async {
    if (cart.isEmpty) throw const PurchaseException('Tu carrito está vacío.');
    try {
      final row = await _client.rpc<dynamic>('place_order', params: orderParams(cart));
      if (row is Map<String, dynamic>) return Order.fromJson(row);
      throw const PurchaseException('La compra no devolvió un boleto. Intenta de nuevo.');
    } on PurchaseException {
      rethrow;
    } catch (error) {
      final data = toDataException(error);
      throw switch (data.code) {
        'SEATS_TAKEN' => const PurchaseException(
          'Alguien acaba de comprar uno de tus asientos. Elige otros.',
          seatsTaken: true,
        ),
        'NOT_AUTHENTICATED' || 'AUTH' => const PurchaseException('Inicia sesión para completar la compra.'),
        'TOO_MANY_SEATS' => const PurchaseException('Puedes comprar hasta 8 boletos por orden.'),
        _ when data.isNetworkError => const PurchaseException('Sin conexión. Revisa tu internet e intenta de nuevo.'),
        _ => const PurchaseException('No se pudo completar la compra. Intenta de nuevo.'),
      };
    }
  }

  @override
  Future<List<Order>> myOrders() => guardSupabase(() async {
    final rows = await _client.from('orders').select().order('created_at', ascending: false).limit(50);
    return rows.map(Order.fromJson).toList();
  }, fallback: 'No se pudieron cargar tus boletos.');

  /// Parámetros de `place_order`. Si no hay asientos, es una orden solo de
  /// dulcería y no se mandan datos de función.
  static Map<String, dynamic> orderParams(Cart cart) {
    final tickets = cart.hasTickets;
    final showtime = cart.showtime;
    final movie = cart.movie;
    return {
      'p_movie_id': tickets ? movie!.id : null,
      'p_movie_title': tickets ? movie!.title : null,
      'p_poster_url': tickets ? movie!.posterUrl : null,
      'p_showtime_id': tickets ? showtime!.id : null,
      'p_starts_at': tickets ? showtime!.startsAt.toUtc().toIso8601String() : null,
      'p_format': tickets ? showtime!.format.label : null,
      'p_language': tickets ? showtime!.language.label : null,
      'p_hall': tickets ? showtime!.hallLabel : null,
      'p_seats': tickets ? cart.seats : const <String>[],
      'p_ticket_unit_price': tickets ? showtime!.price : 0,
      'p_snacks': [for (final line in cart.snackLines) line.toJson()],
      'p_service_fee': cart.serviceFee,
      'p_total': cart.total,
    };
  }
}

/// Sin Supabase configurado: se puede explorar la cartelera, pero no comprar.
class UnavailableCinemaRepository implements CinemaRepository {
  const UnavailableCinemaRepository();

  @override
  Future<Set<String>> takenSeats(String showtimeId) async => const {};

  @override
  Future<Order> placeOrder(Cart cart) =>
      Future.error(const PurchaseException('Las compras estarán disponibles cuando conectemos la base de datos (Supabase).'));

  @override
  Future<List<Order>> myOrders() async => const [];
}
