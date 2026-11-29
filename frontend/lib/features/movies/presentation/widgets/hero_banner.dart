import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/core/widgets/rating_badge.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

/// Película destacada en la parte superior del inicio.
class HeroBanner extends StatelessWidget {
  const HeroBanner({super.key, required this.movie});

  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AspectRatio(
      aspectRatio: 4 / 3,
      child: Stack(
        fit: StackFit.expand,
        children: [
          AppNetworkImage(url: movie.backdropUrl ?? movie.posterUrl),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                stops: [0.35, 1],
                colors: [Colors.transparent, AppColors.background],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 12,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'EN TENDENCIA',
                      style: text.labelSmall?.copyWith(color: AppColors.accent, letterSpacing: 1.4),
                    ),
                    const SizedBox(width: 8),
                    if (movie.voteAverage > 0) RatingBadge(rating: movie.voteAverage),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  movie.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w800, height: 1.1),
                ),
                if (movie.overview.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    movie.overview,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(color: AppColors.textMuted),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => context.push('/movie/${movie.id}'),
                  icon: const Icon(Icons.info_outline_rounded),
                  label: const Text('Ver detalles'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
