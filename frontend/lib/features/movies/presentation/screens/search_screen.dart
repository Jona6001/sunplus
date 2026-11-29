import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/widgets/movie_section.dart';
import 'package:sunplus/core/widgets/state_views.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/providers/movies_providers.dart';
import 'package:sunplus/features/movies/presentation/widgets/paged_movie_grid.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const _debounce = Duration(milliseconds: 450);
  static const _minLength = 2;

  final _controller = TextEditingController();
  Timer? _timer;
  String _query = '';

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  /// Espera a que el usuario deje de escribir para no pedir en cada tecla.
  void _onChanged(String value) {
    _timer?.cancel();
    _timer = Timer(_debounce, () => setState(() => _query = value.trim()));
  }

  void _clear() {
    _timer?.cancel();
    _controller.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final hasQuery = _query.length >= _minLength;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        toolbarHeight: 72,
        title: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => TextField(
            controller: _controller,
            onChanged: _onChanged,
            textInputAction: TextInputAction.search,
            onSubmitted: (value) {
              _timer?.cancel();
              setState(() => _query = value.trim());
            },
            decoration: InputDecoration(
              hintText: 'Buscar películas…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _controller.text.isEmpty
                  ? null
                  : IconButton(tooltip: 'Borrar', icon: const Icon(Icons.close_rounded), onPressed: _clear),
            ),
          ),
        ),
      ),
      body: hasQuery
          ? PagedMovieGrid(
              key: ValueKey(_query),
              query: SearchQuery(_query),
              emptyTitle: 'Sin resultados',
              emptyMessage: 'No encontramos películas para "$_query".',
            )
          : const _GenreBrowser(),
    );
  }
}

/// Cuando no hay búsqueda: explorar por género.
class _GenreBrowser extends ConsumerWidget {
  const _GenreBrowser();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final genres = ref.watch(genresProvider);

    return genres.when(
      loading: () => const LoadingView(),
      error: (error, _) => ErrorView(error: error, onRetry: () => ref.invalidate(genresProvider)),
      data: (list) => ListView(
        children: [
          const SectionHeader(title: 'Explorar por género'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final genre in list)
                  ActionChip(
                    label: Text(genre.name),
                    onPressed: () => context.push(
                      Uri(path: '/browse/genre/${genre.id}', queryParameters: {'name': genre.name}).toString(),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
