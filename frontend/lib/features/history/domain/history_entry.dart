import 'package:flutter/foundation.dart';

/// Qué se vio: la película completa o su tráiler.
enum WatchKind {
  movie('Película'),
  trailer('Tráiler');

  const WatchKind(this.label);
  final String label;
}

/// Un registro del historial. Se guarda por (movieId, kind): volver a ver
/// algo actualiza la entrada existente en lugar de duplicarla.
@immutable
class HistoryEntry {
  const HistoryEntry({
    required this.movieId,
    required this.title,
    required this.kind,
    required this.watchedAt,
    this.posterUrl,
    this.backdropUrl,
    this.positionSeconds = 0,
    this.durationSeconds = 0,
  });

  factory HistoryEntry.fromJson(Map<String, dynamic> json) => HistoryEntry(
    movieId: (json['movieId'] as num).toInt(),
    title: json['title'] as String? ?? '',
    kind: WatchKind.values.asNameMap()[json['kind']] ?? WatchKind.movie,
    watchedAt: DateTime.tryParse(json['watchedAt'] as String? ?? '') ?? DateTime.fromMillisecondsSinceEpoch(0),
    posterUrl: json['posterUrl'] as String?,
    backdropUrl: json['backdropUrl'] as String?,
    positionSeconds: (json['positionSeconds'] as num?)?.toInt() ?? 0,
    durationSeconds: (json['durationSeconds'] as num?)?.toInt() ?? 0,
  );

  /// Porcentaje a partir del cual se considera "vista".
  static const finishedThreshold = 0.95;

  final int movieId;
  final String title;
  final WatchKind kind;
  final DateTime watchedAt;
  final String? posterUrl;
  final String? backdropUrl;
  final int positionSeconds;
  final int durationSeconds;

  /// Identificador estable, también útil como clave en Supabase.
  String get id => '${kind.name}-$movieId';

  double get progress => durationSeconds > 0 ? (positionSeconds / durationSeconds).clamp(0.0, 1.0) : 0;

  bool get isFinished => progress >= finishedThreshold;

  /// Película empezada y sin terminar → aparece en "Continuar viendo".
  bool get canResume => kind == WatchKind.movie && positionSeconds > 5 && !isFinished;

  HistoryEntry copyWith({DateTime? watchedAt, int? positionSeconds, int? durationSeconds}) => HistoryEntry(
    movieId: movieId,
    title: title,
    kind: kind,
    watchedAt: watchedAt ?? this.watchedAt,
    posterUrl: posterUrl,
    backdropUrl: backdropUrl,
    positionSeconds: positionSeconds ?? this.positionSeconds,
    durationSeconds: durationSeconds ?? this.durationSeconds,
  );

  Map<String, dynamic> toJson() => {
    'movieId': movieId,
    'title': title,
    'kind': kind.name,
    'watchedAt': watchedAt.toIso8601String(),
    'posterUrl': posterUrl,
    'backdropUrl': backdropUrl,
    'positionSeconds': positionSeconds,
    'durationSeconds': durationSeconds,
  };

  @override
  bool operator ==(Object other) =>
      other is HistoryEntry &&
      other.movieId == movieId &&
      other.kind == kind &&
      other.watchedAt == watchedAt &&
      other.positionSeconds == positionSeconds &&
      other.durationSeconds == durationSeconds;

  @override
  int get hashCode => Object.hash(movieId, kind, watchedAt, positionSeconds, durationSeconds);
}
