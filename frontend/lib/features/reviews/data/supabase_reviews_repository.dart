import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/movies/domain/entities/movie.dart';
import 'package:sunplus/features/reviews/domain/review.dart';
import 'package:sunplus/features/reviews/domain/reviews_repository.dart';

/// Tabla `reviews` de Supabase. Lectura pública; cada quien edita solo las
/// suyas (RLS). El nombre del autor lo pone la base de datos.
class SupabaseReviewsRepository implements ReviewsRepository {
  SupabaseReviewsRepository(this._client);

  static const table = 'reviews';

  final SupabaseClient _client;

  @override
  Future<List<Review>> forMovie(int movieId) => guardSupabase(() async {
    final rows = await _client
        .from(table)
        .select()
        .eq('movie_id', movieId)
        .order('updated_at', ascending: false)
        .limit(50);
    return rows.map(Review.fromSupabase).toList();
  }, fallback: 'No se pudieron cargar las reseñas.');

  @override
  Future<List<Review>> byUser(String userId) => guardSupabase(() async {
    final rows = await _client.from(table).select().eq('user_id', userId).order('updated_at', ascending: false);
    return rows.map(Review.fromSupabase).toList();
  }, fallback: 'No se pudieron cargar tus reseñas.');

  @override
  Future<void> save({required Movie movie, required int rating, required String comment}) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const DataException('Inicia sesión para escribir una reseña.');
    await guardSupabase(
      () => _client.from(table).upsert({
        'user_id': userId,
        'movie_id': movie.id,
        'movie_title': movie.title,
        'poster_url': movie.posterUrl,
        'rating': rating.clamp(1, 5),
        'comment': comment.trim(),
      }, onConflict: 'user_id,movie_id'),
      fallback: 'No se pudo guardar tu reseña.',
    );
  }

  @override
  Future<void> delete(int movieId) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) return;
    await guardSupabase(
      () => _client.from(table).delete().eq('user_id', userId).eq('movie_id', movieId),
      fallback: 'No se pudo borrar tu reseña.',
    );
  }
}

/// Sin Supabase: no hay reseñas de usuarios (solo las de TMDB).
class UnavailableReviewsRepository implements ReviewsRepository {
  const UnavailableReviewsRepository();

  static const _message = 'Las reseñas estarán disponibles cuando conectemos la base de datos (Supabase).';

  @override
  Future<List<Review>> forMovie(int movieId) async => const [];

  @override
  Future<List<Review>> byUser(String userId) async => const [];

  @override
  Future<void> save({required Movie movie, required int rating, required String comment}) =>
      Future.error(const DataException(_message));

  @override
  Future<void> delete(int movieId) => Future.error(const DataException(_message));
}
