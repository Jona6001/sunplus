import 'package:flutter/foundation.dart';

enum ReviewSource { sunplus, tmdb }

/// Reseña de un usuario de SunPlus (Supabase) o de TMDB.
@immutable
class Review {
  const Review({
    required this.id,
    required this.source,
    required this.movieId,
    required this.authorName,
    required this.content,
    required this.createdAt,
    this.rating,
    this.userId,
    this.avatarUrl,
    this.url,
    this.movieTitle,
    this.posterUrl,
  });

  /// Fila de la tabla `reviews` de Supabase.
  factory Review.fromSupabase(Map<String, dynamic> row) => Review(
    id: row['id'] as String? ?? '',
    source: ReviewSource.sunplus,
    movieId: (row['movie_id'] as num?)?.toInt() ?? 0,
    authorName: row['author_name'] as String? ?? 'Usuario de SunPlus',
    content: row['comment'] as String? ?? '',
    createdAt: _parseDate(row['updated_at'] ?? row['created_at']),
    rating: (row['rating'] as num?)?.toDouble(),
    userId: row['user_id'] as String?,
    movieTitle: row['movie_title'] as String?,
    posterUrl: row['poster_url'] as String?,
  );

  /// Reseña del backend (`/api/movies/:id/reviews`). TMDB califica de 0 a
  /// 10; aquí se pasa a estrellas (0–5).
  factory Review.fromTmdbJson(Map<String, dynamic> json, {required int movieId}) {
    final rating = (json['rating'] as num?)?.toDouble();
    return Review(
      id: json['id'] as String? ?? '',
      source: ReviewSource.tmdb,
      movieId: movieId,
      authorName: json['author'] as String? ?? 'Usuario de TMDB',
      content: json['content'] as String? ?? '',
      createdAt: _parseDate(json['createdAt']),
      rating: rating == null ? null : (rating / 2).clamp(0, 5).toDouble(),
      avatarUrl: json['avatarUrl'] as String?,
      url: json['url'] as String?,
    );
  }

  static const maxCommentLength = 1000;

  final String id;
  final ReviewSource source;
  final int movieId;
  final String authorName;
  final String content;
  final DateTime createdAt;

  /// Estrellas de 0 a 5, o null si el autor no calificó (solo TMDB).
  final double? rating;

  /// Autor en SunPlus (para saber si es la reseña propia).
  final String? userId;
  final String? avatarUrl;

  /// Enlace a la reseña completa en TMDB.
  final String? url;

  final String? movieTitle;
  final String? posterUrl;

  static DateTime _parseDate(Object? value) =>
      DateTime.tryParse(value as String? ?? '')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0);
}

/// Página de reseñas de TMDB y el idioma en que vinieron.
@immutable
class ReviewPage {
  const ReviewPage({required this.reviews, required this.totalResults, this.language = ''});

  factory ReviewPage.fromJson(Map<String, dynamic> json, {required int movieId}) {
    final raw = json['results'];
    return ReviewPage(
      reviews: raw is List
          ? raw.whereType<Map<String, dynamic>>().map((r) => Review.fromTmdbJson(r, movieId: movieId)).toList()
          : const [],
      totalResults: (json['totalResults'] as num?)?.toInt() ?? 0,
      language: json['language'] as String? ?? '',
    );
  }

  static const empty = ReviewPage(reviews: [], totalResults: 0);

  final List<Review> reviews;
  final int totalResults;
  final String language;

  bool get isEnglish => language.startsWith('en');
}

/// Promedio y cantidad de reseñas de SunPlus.
@immutable
class RatingSummary {
  const RatingSummary({required this.average, required this.count});

  factory RatingSummary.of(Iterable<Review> reviews) {
    final ratings = reviews.map((r) => r.rating).nonNulls.toList();
    if (ratings.isEmpty) return const RatingSummary(average: 0, count: 0);
    return RatingSummary(average: ratings.reduce((a, b) => a + b) / ratings.length, count: ratings.length);
  }

  final double average;
  final int count;
}
