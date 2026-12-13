import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/cinema/data/supabase_cinema_repository.dart';
import 'package:sunplus/features/cinema/domain/cart.dart';
import 'package:sunplus/features/cinema/domain/cinema_repository.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/domain/seat_map.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';

final cinemaRepositoryProvider = Provider<CinemaRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? const UnavailableCinemaRepository() : SupabaseCinemaRepository(client);
});

/// Asientos ocupados de una función: los vendidos de verdad (Supabase) más
/// los de "taquilla" ficticios.
final occupiedSeatsProvider = FutureProvider.autoDispose.family<Set<String>, String>((ref, showtimeId) async {
  final sold = await ref.watch(cinemaRepositoryProvider).takenSeats(showtimeId);
  return {...SeatMap.houseOccupied(showtimeId), ...sold};
});

/// Compras del usuario con sesión (vacío si es invitado).
final myOrdersProvider = FutureProvider<List<Order>>((ref) async {
  if (ref.watch(currentUserIdProvider) == null) return const [];
  return ref.watch(cinemaRepositoryProvider).myOrders();
});

/// Ids de "En cines" (2 primeras páginas) para saber qué se puede comprar.
/// Si falla, se usa solo la fecha de estreno.
final nowPlayingIdsProvider = FutureProvider<Set<int>>((ref) async {
  final repository = ref.watch(moviesRepositoryProvider);
  try {
    final pages = await Future.wait([
      repository.fetch(const CategoryQuery(MovieCategory.nowPlaying)),
      repository.fetch(const CategoryQuery(MovieCategory.nowPlaying), page: 2),
    ]);
    return {for (final page in pages) ...page.results.map((m) => m.id)};
  } catch (_) {
    return const {};
  }
});

/// ¿Se pueden comprar boletos para esta película?
final inTheatersProvider = Provider.family<bool, Movie>((ref, movie) {
  final ids = ref.watch(nowPlayingIdsProvider).value ?? const {};
  return isInTheaters(movie, ids, now: DateTime.now());
});

final cartControllerProvider = NotifierProvider<CartController, Cart>(CartController.new);

/// Carrito global: función, asientos y dulcería. Se vacía al comprar.
class CartController extends Notifier<Cart> {
  @override
  Cart build() => const Cart();

  void selectShowtime(Movie movie, Showtime showtime) => state = state.withShowtime(movie, showtime);

  /// false si ya se alcanzó el máximo de asientos.
  bool toggleSeat(String seat) {
    final next = state.toggleSeat(seat);
    if (identical(next, state)) return false;
    state = next;
    return true;
  }

  void removeSeats(Iterable<String> seats) => state = state.withoutSeats(seats);

  void setSnackQuantity(String snackId, int quantity) => state = state.withSnackQuantity(snackId, quantity);

  void clearTickets() => state = state.withoutTickets();

  void clear() => state = const Cart();
}
