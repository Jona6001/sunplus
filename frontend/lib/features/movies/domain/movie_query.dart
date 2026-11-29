import 'package:flutter/foundation.dart';

/// Listas fijas que expone el backend en `/api/movies/<slug>`.
enum MovieCategory {
  trending('trending', 'Tendencias de la semana'),
  popular('popular', 'Populares'),
  topRated('top-rated', 'Mejor valoradas'),
  nowPlaying('now-playing', 'En cines'),
  upcoming('upcoming', 'Próximamente');

  const MovieCategory(this.slug, this.label);

  final String slug;
  final String label;

  static MovieCategory? fromSlug(String slug) {
    for (final category in values) {
      if (category.slug == slug) return category;
    }
    return null;
  }
}

/// Qué lista paginada de películas pedir. Se usa como clave de providers,
/// por eso cada variante implementa igualdad por valor.
@immutable
sealed class MovieQuery {
  const MovieQuery();
}

final class CategoryQuery extends MovieQuery {
  const CategoryQuery(this.category);
  final MovieCategory category;

  @override
  bool operator ==(Object other) => other is CategoryQuery && other.category == category;
  @override
  int get hashCode => Object.hash(CategoryQuery, category);
}

final class SearchQuery extends MovieQuery {
  const SearchQuery(this.text);
  final String text;

  @override
  bool operator ==(Object other) => other is SearchQuery && other.text == text;
  @override
  int get hashCode => Object.hash(SearchQuery, text);
}

final class GenreQuery extends MovieQuery {
  const GenreQuery(this.genreId);
  final int genreId;

  @override
  bool operator ==(Object other) => other is GenreQuery && other.genreId == genreId;
  @override
  int get hashCode => Object.hash(GenreQuery, genreId);
}
