import 'package:material_ui/material_ui.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';
import 'package:sunplus/features/movies/presentation/widgets/paged_movie_grid.dart';

/// "Ver todo" de una categoría o un género, con scroll infinito.
class BrowseScreen extends StatelessWidget {
  const BrowseScreen({super.key, required this.title, required this.query});

  final String title;
  final MovieQuery query;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: PagedMovieGrid(query: query),
    );
  }
}
