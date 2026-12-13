import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/utils/formatters.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/cinema/presentation/widgets/cinema_widgets.dart';
import 'package:sunplus/features/reviews/presentation/reviews_providers.dart';
import 'package:sunplus/features/reviews/presentation/widgets/star_rating.dart';

/// Lista de reseñas que escribió el usuario.
class MyReviewsScreen extends ConsumerWidget {
  const MyReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(currentUserIdProvider) != null;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mis reseñas')),
      body: !signedIn
          ? const EmptyView(icon: Icons.rate_review_outlined, title: 'Inicia sesión para ver tus reseñas')
          : ref
                .watch(myReviewsProvider)
                .when(
                  loading: () => const LoadingView(),
                  error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(myReviewsProvider)),
                  data: (reviews) => reviews.isEmpty
                      ? const EmptyView(
                          icon: Icons.rate_review_outlined,
                          title: 'Aún no escribes reseñas',
                          message: 'Abre cualquier película y toca "Escribir reseña".',
                        )
                      : ListView.separated(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: reviews.length,
                          separatorBuilder: (_, _) => const Divider(height: 1, indent: 80),
                          itemBuilder: (_, i) {
                            final review = reviews[i];
                            return InkWell(
                              onTap: () => context.push('/movie/${review.movieId}'),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    PosterThumb(url: review.posterUrl, width: 48),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            review.movieTitle ?? 'Película',
                                            style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                                          ),
                                          const SizedBox(height: 2),
                                          StarRating(rating: review.rating ?? 0, size: 15),
                                          if (review.content.isNotEmpty) ...[
                                            const SizedBox(height: 4),
                                            Text(review.content, maxLines: 3, overflow: TextOverflow.ellipsis),
                                          ],
                                          const SizedBox(height: 2),
                                          Text(
                                            timeAgo(review.createdAt),
                                            style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
    );
  }
}
