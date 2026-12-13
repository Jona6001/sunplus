import 'package:flutter_test/flutter_test.dart';
import 'package:sunplus/features/auth/data/supabase_auth_repository.dart';
import 'package:sunplus/features/history/data/supabase_history_repository.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/reviews/domain/review.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

void main() {
  group('Review', () {
    test('fila de Supabase', () {
      final review = Review.fromSupabase({
        'id': 'a1',
        'user_id': 'u1',
        'movie_id': 550,
        'movie_title': 'El club de la pelea',
        'rating': 4,
        'comment': '¡Gran final!',
        'author_name': 'Jona',
        'created_at': '2026-12-01T10:00:00+00:00',
        'updated_at': '2026-12-02T10:00:00+00:00',
      });
      expect(review.source, ReviewSource.sunplus);
      expect(review.rating, 4);
      expect(review.authorName, 'Jona');
      expect(review.userId, 'u1');
      expect(review.createdAt.toUtc(), DateTime.utc(2026, 12, 2, 10), reason: 'usa la fecha de edición');
    });

    test('TMDB: calificación de 0–10 pasa a 0–5 estrellas; sin calificación = null', () {
      final rated = Review.fromTmdbJson({'id': 't1', 'author': 'Ana', 'rating': 7, 'content': 'Bien'}, movieId: 1);
      expect(rated.rating, 3.5);
      expect(rated.source, ReviewSource.tmdb);
      final unrated = Review.fromTmdbJson({'id': 't2', 'author': 'Leo', 'rating': null, 'content': 'Ok'}, movieId: 1);
      expect(unrated.rating, isNull);
    });

    test('página de TMDB e idioma', () {
      final page = ReviewPage.fromJson({
        'results': [
          {'id': 't1', 'author': 'Ana', 'rating': 8, 'content': 'Great'},
          'basura',
        ],
        'totalResults': 12,
        'language': 'en-US',
      }, movieId: 550);
      expect(page.reviews, hasLength(1));
      expect(page.totalResults, 12);
      expect(page.isEnglish, isTrue);
    });

    test('promedio de SunPlus ignora reseñas sin calificación', () {
      final summary = RatingSummary.of([
        Review(id: '1', source: ReviewSource.sunplus, movieId: 1, authorName: 'a', content: '', createdAt: DateTime(2026), rating: 5),
        Review(id: '2', source: ReviewSource.sunplus, movieId: 1, authorName: 'b', content: '', createdAt: DateTime(2026), rating: 3),
        Review(id: '3', source: ReviewSource.tmdb, movieId: 1, authorName: 'c', content: '', createdAt: DateTime(2026)),
      ]);
      expect(summary.count, 2);
      expect(summary.average, 4);
      expect(RatingSummary.of(const []).count, 0);
    });
  });

  group('SupabaseHistoryRepository (mapeo)', () {
    test('ida y vuelta entre HistoryEntry y la fila de la tabla', () {
      final entry = HistoryEntry(
        movieId: 10378,
        title: 'Big Buck Bunny',
        kind: WatchKind.movie,
        watchedAt: DateTime.utc(2026, 12, 13, 18),
        posterUrl: 'https://image.tmdb.org/t/p/w500/p.jpg',
        positionSeconds: 120,
        durationSeconds: 596,
      );
      final row = SupabaseHistoryRepository.toRow(entry, 'user-1');
      expect(row['user_id'], 'user-1');
      expect(row['kind'], 'movie');
      expect(row['position_seconds'], 120);

      final back = SupabaseHistoryRepository.fromRow(row);
      expect(back.id, entry.id);
      expect(back.positionSeconds, 120);
      expect(back.watchedAt.isAtSameMomentAs(entry.watchedAt), isTrue);
    });

    test('id de entrada → (tipo, película)', () {
      expect(SupabaseHistoryRepository.parseEntryId('movie-10378'), ('movie', 10378));
      expect(SupabaseHistoryRepository.parseEntryId('trailer-5'), ('trailer', 5));
    });
  });

  test('mensajes de error de Supabase Auth en español', () {
    String message(String code) => SupabaseAuthRepository.messageFor(sb.AuthApiException('x', code: code));
    expect(message('invalid_credentials'), 'Correo o contraseña incorrectos.');
    expect(message('user_already_exists'), contains('Ya existe'));
    expect(message('weak_password'), contains('débil'));
    expect(SupabaseAuthRepository.messageFor(sb.AuthRetryableFetchException()), contains('conectar'));
  });
}
