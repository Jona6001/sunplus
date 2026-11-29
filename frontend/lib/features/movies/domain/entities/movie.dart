import 'package:flutter/foundation.dart';

/// Película resumida (listas, carruseles, búsqueda).
@immutable
class Movie {
  const Movie({
    required this.id,
    required this.title,
    this.originalTitle = '',
    this.overview = '',
    this.posterUrl,
    this.backdropUrl,
    this.releaseDate,
    this.voteAverage = 0,
    this.voteCount = 0,
    this.genreIds = const [],
  });

  factory Movie.fromJson(Map<String, dynamic> json) => Movie(
    id: (json['id'] as num).toInt(),
    title: json['title'] as String? ?? '',
    originalTitle: json['originalTitle'] as String? ?? '',
    overview: json['overview'] as String? ?? '',
    posterUrl: json['posterUrl'] as String?,
    backdropUrl: json['backdropUrl'] as String?,
    releaseDate: DateTime.tryParse(json['releaseDate'] as String? ?? ''),
    voteAverage: (json['voteAverage'] as num?)?.toDouble() ?? 0,
    voteCount: (json['voteCount'] as num?)?.toInt() ?? 0,
    genreIds: (json['genreIds'] as List?)?.whereType<num>().map((n) => n.toInt()).toList() ?? const [],
  );

  final int id;
  final String title;
  final String originalTitle;
  final String overview;
  final String? posterUrl;
  final String? backdropUrl;
  final DateTime? releaseDate;
  final double voteAverage;
  final int voteCount;
  final List<int> genreIds;

  int? get year => releaseDate?.year;

  @override
  bool operator ==(Object other) => other is Movie && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Respuesta paginada del backend.
@immutable
class Paged<T> {
  const Paged({
    required this.page,
    required this.totalPages,
    required this.totalResults,
    required this.results,
  });

  factory Paged.fromJson(Map<String, dynamic> json, T Function(Map<String, dynamic>) fromItem) => Paged(
    page: (json['page'] as num?)?.toInt() ?? 1,
    totalPages: (json['totalPages'] as num?)?.toInt() ?? 1,
    totalResults: (json['totalResults'] as num?)?.toInt() ?? 0,
    results: parseJsonList(json['results'], fromItem),
  );

  final int page;
  final int totalPages;
  final int totalResults;
  final List<T> results;

  bool get hasMore => page < totalPages;
}

/// Convierte una lista JSON en objetos, ignorando elementos con forma inválida.
List<T> parseJsonList<T>(Object? raw, T Function(Map<String, dynamic>) fromItem) {
  if (raw is! List) return const [];
  return raw.whereType<Map<String, dynamic>>().map(fromItem).toList();
}
