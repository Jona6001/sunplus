import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/router/scaffold_with_nav_bar.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/login_screen.dart';
import 'package:sunplus/features/auth/presentation/register_screen.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/cinema/presentation/cartelera_screen.dart';
import 'package:sunplus/features/cinema/presentation/checkout_screen.dart';
import 'package:sunplus/features/cinema/presentation/my_tickets_screen.dart';
import 'package:sunplus/features/cinema/presentation/seat_selection_screen.dart';
import 'package:sunplus/features/cinema/presentation/showtimes_screen.dart';
import 'package:sunplus/features/cinema/presentation/snack_shop_screen.dart';
import 'package:sunplus/features/cinema/presentation/ticket_screen.dart';
import 'package:sunplus/features/history/presentation/history_screen.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/screens/browse_screen.dart';
import 'package:sunplus/features/movies/presentation/screens/home_screen.dart';
import 'package:sunplus/features/movies/presentation/screens/movie_detail_screen.dart';
import 'package:sunplus/features/movies/presentation/screens/search_screen.dart';
import 'package:sunplus/features/player/presentation/movie_player_screen.dart';
import 'package:sunplus/features/player/presentation/trailer_player_screen.dart';
import 'package:sunplus/features/profile/presentation/profile_screen.dart';
import 'package:sunplus/features/reviews/presentation/my_reviews_screen.dart';

/// Rutas de la app:
///
/// Pestañas (barra inferior): `/`, `/cartelera`, `/search`, `/history`, `/profile`
/// Pantalla completa: `/movie/:id`, `/movie/:id/trailer`, `/movie/:id/watch`,
/// `/movie/:id/showtimes`, `/browse/category/:slug`, `/browse/genre/:id?name=`,
/// `/login?reason=`, `/register`
/// Compra: `/checkout/seats`, `/dulceria?flow=tickets|return=checkout`,
/// `/checkout`, `/tickets`, `/tickets/:code`. Reseñas: `/reviews/mine`
final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/',
    debugLogDiagnostics: kDebugMode,
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => ScaffoldWithNavBar(navigationShell: shell),
        branches: [
          StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const HomeScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/cartelera', builder: (_, _) => const CarteleraScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/search', builder: (_, _) => const SearchScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/history', builder: (_, _) => const HistoryScreen())]),
          StatefulShellBranch(routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())]),
        ],
      ),
      GoRoute(
        path: '/movie/:id',
        builder: (_, state) => _withMovieId(state, (id) => MovieDetailScreen(movieId: id)),
      ),
      GoRoute(
        path: '/movie/:id/trailer',
        builder: (_, state) => _withMovieId(state, (id) => TrailerPlayerScreen(movieId: id)),
      ),
      GoRoute(
        path: '/movie/:id/watch',
        builder: (_, state) => _withMovieId(state, (id) => MoviePlayerScreen(movieId: id)),
      ),
      GoRoute(
        path: '/movie/:id/showtimes',
        builder: (_, state) => _withMovieId(state, (id) => ShowtimesScreen(movieId: id)),
      ),
      GoRoute(
        path: '/checkout/seats',
        builder: (_, state) =>
            SeatSelectionScreen(returnToCheckout: state.uri.queryParameters['return'] == 'checkout'),
      ),
      GoRoute(
        path: '/dulceria',
        builder: (_, state) {
          final query = state.uri.queryParameters;
          final mode = query['return'] == 'checkout'
              ? SnackShopMode.editFromCheckout
              : (query['flow'] == 'tickets' ? SnackShopMode.ticketFlow : SnackShopMode.standalone);
          return SnackShopScreen(mode: mode);
        },
      ),
      GoRoute(path: '/checkout', builder: (_, _) => const CheckoutScreen()),
      GoRoute(path: '/tickets', builder: (_, _) => const MyTicketsScreen()),
      GoRoute(
        path: '/tickets/:code',
        builder: (_, state) => TicketScreen(
          code: state.pathParameters['code'] ?? '',
          initial: state.extra is Order ? state.extra! as Order : null,
        ),
      ),
      GoRoute(path: '/reviews/mine', builder: (_, _) => const MyReviewsScreen()),
      GoRoute(
        path: '/browse/category/:slug',
        builder: (_, state) {
          final category = MovieCategory.fromSlug(state.pathParameters['slug'] ?? '');
          if (category == null) return const NotFoundScreen();
          return BrowseScreen(title: category.label, query: CategoryQuery(category));
        },
      ),
      GoRoute(
        path: '/browse/genre/:id',
        builder: (_, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '');
          if (id == null) return const NotFoundScreen();
          return BrowseScreen(title: state.uri.queryParameters['name'] ?? 'Género', query: GenreQuery(id));
        },
      ),
      GoRoute(path: '/login', builder: (_, state) => LoginScreen(reason: state.uri.queryParameters['reason'])),
      GoRoute(
        path: '/register',
        builder: (_, state) => RegisterScreen(openedFromLogin: state.uri.queryParameters['from'] == 'login'),
      ),
    ],
    errorBuilder: (_, _) => const NotFoundScreen(),
  );
  ref.onDispose(router.dispose);
  return router;
});

Widget _withMovieId(GoRouterState state, Widget Function(int id) builder) {
  final id = int.tryParse(state.pathParameters['id'] ?? '');
  return id == null || id <= 0 ? const NotFoundScreen() : builder(id);
}

class NotFoundScreen extends StatelessWidget {
  const NotFoundScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const EmptyView(icon: Icons.explore_off_outlined, title: 'No encontramos esta página'),
          FilledButton(onPressed: () => context.go('/'), child: const Text('Ir al inicio')),
        ],
      ),
    );
  }
}
