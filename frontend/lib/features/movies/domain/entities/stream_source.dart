import 'package:flutter/foundation.dart';

enum StreamFormat { hls, mp4 }

/// Fuente de video para ver una película completa (catálogo legal del backend).
@immutable
class StreamSource {
  const StreamSource({
    required this.movieId,
    required this.title,
    required this.url,
    required this.format,
    required this.license,
    required this.attribution,
  });

  factory StreamSource.fromJson(Map<String, dynamic> json) => StreamSource(
    movieId: (json['movieId'] as num).toInt(),
    title: json['title'] as String? ?? '',
    url: json['url'] as String,
    format: json['format'] == 'hls' ? StreamFormat.hls : StreamFormat.mp4,
    license: json['license'] as String? ?? '',
    attribution: json['attribution'] as String? ?? '',
  );

  final int movieId;
  final String title;
  final String url;
  final StreamFormat format;
  final String license;
  final String attribution;

  /// Texto de crédito obligatorio para licencias CC BY.
  String get credits => [license, attribution].where((s) => s.isNotEmpty).join(' · ');
}
