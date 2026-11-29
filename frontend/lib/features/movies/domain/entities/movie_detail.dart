import 'package:flutter/foundation.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/stream_source.dart';

@immutable
class Genre {
  const Genre({required this.id, required this.name});

  factory Genre.fromJson(Map<String, dynamic> json) =>
      Genre(id: (json['id'] as num).toInt(), name: json['name'] as String? ?? '');

  final int id;
  final String name;
}

@immutable
class CastMember {
  const CastMember({required this.id, required this.name, this.character = '', this.profileUrl});

  factory CastMember.fromJson(Map<String, dynamic> json) => CastMember(
    id: (json['id'] as num).toInt(),
    name: json['name'] as String? ?? '',
    character: json['character'] as String? ?? '',
    profileUrl: json['profileUrl'] as String?,
  );

  final int id;
  final String name;
  final String character;
  final String? profileUrl;
}

/// Tráiler de YouTube elegido por el backend.
@immutable
class Trailer {
  const Trailer({required this.key, required this.name, required this.url, this.language = ''});

  factory Trailer.fromJson(Map<String, dynamic> json) => Trailer(
    key: json['key'] as String,
    name: json['name'] as String? ?? 'Tráiler',
    url: json['url'] as String? ?? 'https://www.youtube.com/watch?v=${json['key']}',
    language: json['language'] as String? ?? '',
  );

  /// Id del video en YouTube.
  final String key;
  final String name;
  final String url;
  final String language;
}

/// Detalle completo de una película (`GET /api/movies/:id`).
@immutable
class MovieDetail {
  const MovieDetail({
    required this.movie,
    this.tagline,
    this.runtime,
    this.status = '',
    this.genres = const [],
    this.cast = const [],
    this.trailer,
    this.similar = const [],
    this.stream,
  });

  factory MovieDetail.fromJson(Map<String, dynamic> json) => MovieDetail(
    movie: Movie.fromJson(json),
    tagline: json['tagline'] as String?,
    runtime: (json['runtime'] as num?)?.toInt(),
    status: json['status'] as String? ?? '',
    genres: parseJsonList(json['genres'], Genre.fromJson),
    cast: parseJsonList(json['cast'], CastMember.fromJson),
    trailer: json['trailer'] is Map<String, dynamic> ? Trailer.fromJson(json['trailer'] as Map<String, dynamic>) : null,
    similar: parseJsonList(json['similar'], Movie.fromJson),
    stream: json['stream'] is Map<String, dynamic>
        ? StreamSource.fromJson(json['stream'] as Map<String, dynamic>)
        : null,
  );

  final Movie movie;
  final String? tagline;
  final int? runtime;
  final String status;
  final List<Genre> genres;
  final List<CastMember> cast;
  final Trailer? trailer;
  final List<Movie> similar;

  /// Si no es null, la película se puede ver completa.
  final StreamSource? stream;
}
