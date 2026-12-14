import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/icon_avatar.dart';
import 'package:sunplus/features/cinema/domain/showtime.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/widgets/paged_movie_grid.dart';
import 'package:sunplus/features/cinema/presentation/widgets/snack_icons.dart';

/// Pestaña "Cartelera": películas en cines; al tocar una se ven sus funciones.
class CarteleraScreen extends StatelessWidget {
  const CarteleraScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Cartelera'),
        actions: [
          IconButton(
            tooltip: 'Mis boletos',
            icon: const Icon(Icons.confirmation_number_outlined),
            onPressed: () => context.push('/tickets'),
          ),
          const CartIconButton(),
          const SizedBox(width: 4),
        ],
      ),
      body: PagedMovieGrid(
        query: const CategoryQuery(MovieCategory.nowPlaying),
        emptyTitle: 'No hay películas en cartelera',
        onMovieTap: (movie) => context.push('/movie/${movie.id}/showtimes'),
        header: const _CinemaHeader(),
      ),
    );
  }
}

class _CinemaHeader extends StatelessWidget {
  const _CinemaHeader();

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(color: AppColors.textMuted);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.location_on_outlined, size: 18, color: AppColors.accent),
              const SizedBox(width: 6),
              Text(Showtime.cinemaName, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(child: Text('Funciones de hoy y los próximos 7 días', style: muted)),
            ],
          ),
          const SizedBox(height: 12),
          Material(
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: Ink(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xFF3A2A10), AppColors.surface]),
              ),
              child: InkWell(
                onTap: () => context.push('/dulceria'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      const IconAvatar(icon: snackShopIcon, size: 48),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Dulcería', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
                            Text('Combos, palomitas y bebidas para recoger en el cine', style: muted),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text('Elige una película para ver horarios', style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
