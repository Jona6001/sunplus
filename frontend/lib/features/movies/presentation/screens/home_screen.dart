import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/theme/app_theme.dart';
import 'package:sunplus/core/widgets/movie_section.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/history/presentation/widgets/continue_watching_row.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/movies/presentation/widgets/hero_banner.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trending = ref.watch(categoryPreviewProvider(MovieCategory.trending));

    Future<void> refresh() async {
      ref
        ..invalidate(categoryPreviewProvider)
        ..invalidate(streamableMoviesProvider);
      try {
        await ref.read(categoryPreviewProvider(MovieCategory.trending).future);
      } catch (_) {
        // El error ya se muestra en pantalla.
      }
    }

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: refresh,
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              floating: true,
              title: const _Logo(),
              actions: [
                IconButton(
                  tooltip: 'Buscar',
                  icon: const Icon(Icons.search_rounded),
                  onPressed: () => context.go('/search'),
                ),
              ],
            ),
            SliverToBoxAdapter(
              child: trending.when(
                data: (movies) => movies.isEmpty ? const SizedBox.shrink() : HeroBanner(movie: movies.first),
                loading: () => const AspectRatio(aspectRatio: 4 / 3, child: LoadingView()),
                error: (error, _) => SizedBox(
                  height: 280,
                  child: ErrorView(
                    error: error,
                    onRetry: () => ref.invalidate(categoryPreviewProvider(MovieCategory.trending)),
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: ContinueWatchingRow()),
            SliverToBoxAdapter(
              child: MovieSection(
                title: 'Películas completas',
                subtitle: 'Gratis y legales · Creative Commons',
                movies: ref.watch(streamableMoviesProvider),
                onRetry: () => ref.invalidate(streamableMoviesProvider),
              ),
            ),
            for (final category in MovieCategory.values)
              SliverToBoxAdapter(
                child: MovieSection(
                  title: category.label,
                  movies: ref.watch(categoryPreviewProvider(category)),
                  onSeeAll: () => context.push('/browse/category/${category.slug}'),
                  onRetry: () => ref.invalidate(categoryPreviewProvider(category)),
                ),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      const TextSpan(
        children: [
          TextSpan(text: 'Sun'),
          TextSpan(text: 'Plus', style: TextStyle(color: AppColors.accent)),
        ],
      ),
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -0.5),
    );
  }
}
