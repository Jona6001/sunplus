import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/widgets/app_network_image.dart';
import 'package:sunplus/core/widgets/rating_badge.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';

/// Póster 2:3 con calificación y título. Al tocarlo abre el detalle.
class MoviePosterCard extends StatelessWidget {
  const MoviePosterCard({super.key, required this.movie, this.width, this.onTap});

  final Movie movie;

  /// Por defecto abre el detalle de la película.
  final VoidCallback? onTap;

  /// null = ocupa el ancho disponible (grillas).
  final double? width;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(12);
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap ?? () => context.push('/movie/${movie.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: ClipRRect(
                borderRadius: radius,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    AppNetworkImage(url: movie.posterUrl, memCacheWidth: 342),
                    if (movie.voteAverage > 0)
                      Positioned(top: 6, left: 6, child: RatingBadge(rating: movie.voteAverage)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              movie.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}
