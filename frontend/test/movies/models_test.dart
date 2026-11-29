import 'package:flutter_test/flutter_test.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/movies/domain/entities/movie_detail.dart';
import 'package:sunplus/features/movies/domain/entities/stream_source.dart';
import 'package:sunplus/features/movies/domain/movie_query.dart';

/// Respuesta de ejemplo con la misma forma que `GET /api/movies/:id`.
Map<String, dynamic> detailJson({Object? stream, Object? trailer}) => {
  'id': 10378,
  'title': 'Big Buck Bunny',
  'originalTitle': 'Big Buck Bunny',
  'overview': 'Un conejo gigante…',
  'posterUrl': 'https://image.tmdb.org/t/p/w500/poster.jpg',
  'backdropUrl': null,
  'releaseDate': '2008-05-30',
  'voteAverage': 6.4,
  'voteCount': 1200,
  'genreIds': [16, 35],
  'tagline': null,
  'runtime': 10,
  'status': 'Released',
  'genres': [
    {'id': 16, 'name': 'Animación'},
    {'id': 35, 'name': 'Comedia'},
  ],
  'cast': [
    {'id': 1, 'name': 'Bunny', 'character': 'Él mismo', 'profileUrl': null},
  ],
  'trailer': trailer,
  'similar': [
    {'id': 45745, 'title': 'Sintel', 'genreIds': <int>[]},
    'basura que debe ignorarse',
  ],
  'stream': stream,
};

void main() {
  test('Movie.fromJson tolera campos faltantes', () {
    final movie = Movie.fromJson({'id': 1, 'title': 'X', 'releaseDate': ''});
    expect(movie.posterUrl, isNull);
    expect(movie.releaseDate, isNull);
    expect(movie.year, isNull);
    expect(movie.genreIds, isEmpty);
  });

  test('MovieDetail con stream HLS y tráiler', () {
    final detail = MovieDetail.fromJson(
      detailJson(
        stream: {
          'movieId': 10378,
          'title': 'Big Buck Bunny',
          'url': 'https://test-streams.mux.dev/x36xhzz/x36xhzz.m3u8',
          'format': 'hls',
          'license': 'CC BY 3.0',
          'attribution': '© 2008 Blender Foundation',
        },
        trailer: {'key': 'YE7VzlLtp-4', 'name': 'Trailer', 'url': 'https://www.youtube.com/watch?v=YE7VzlLtp-4'},
      ),
    );

    expect(detail.movie.year, 2008);
    expect(detail.genres.map((g) => g.name), ['Animación', 'Comedia']);
    expect(detail.cast.single.character, 'Él mismo');
    expect(detail.similar.single.title, 'Sintel');
    expect(detail.trailer?.key, 'YE7VzlLtp-4');
    expect(detail.stream?.format, StreamFormat.hls);
    expect(detail.stream?.credits, 'CC BY 3.0 · © 2008 Blender Foundation');
  });

  test('MovieDetail sin stream ni tráiler', () {
    final detail = MovieDetail.fromJson(detailJson());
    expect(detail.stream, isNull);
    expect(detail.trailer, isNull);
  });

  test('Paged.hasMore', () {
    final page = Paged.fromJson({'page': 1, 'totalPages': 3, 'totalResults': 50, 'results': []}, Movie.fromJson);
    expect(page.hasMore, isTrue);
    expect(Paged.fromJson({'page': 3, 'totalPages': 3, 'results': []}, Movie.fromJson).hasMore, isFalse);
  });

  test('MovieQuery tiene igualdad por valor (clave de providers)', () {
    expect(const SearchQuery('matrix'), const SearchQuery('matrix'));
    expect(const SearchQuery('matrix').hashCode, const SearchQuery('matrix').hashCode);
    expect(const GenreQuery(28), isNot(const SearchQuery('28')));
    expect(MovieCategory.fromSlug('top-rated'), MovieCategory.topRated);
    expect(MovieCategory.fromSlug('nope'), isNull);
  });
}
