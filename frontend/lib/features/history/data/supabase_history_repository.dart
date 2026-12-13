import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/domain/history_repository.dart';

/// Historial del usuario con sesión, en la tabla `watch_history` de Supabase.
/// Las políticas RLS garantizan que cada quien solo vea lo suyo.
class SupabaseHistoryRepository implements HistoryRepository {
  SupabaseHistoryRepository(this._client, {required this.userId});

  static const table = 'watch_history';
  static const maxEntries = 200;

  final SupabaseClient _client;
  final String userId;

  @override
  Future<List<HistoryEntry>> getAll() => guardSupabase(() async {
    final rows = await _client
        .from(table)
        .select()
        .eq('user_id', userId)
        .order('watched_at', ascending: false)
        .limit(maxEntries);
    return rows.map(fromRow).toList();
  }, fallback: 'No se pudo cargar tu historial.');

  @override
  Future<void> upsert(HistoryEntry entry) => upsertAll([entry]);

  @override
  Future<void> upsertAll(List<HistoryEntry> entries) async {
    if (entries.isEmpty) return;
    await guardSupabase(
      () => _client.from(table).upsert([for (final e in entries) toRow(e, userId)], onConflict: 'user_id,movie_id,kind'),
      fallback: 'No se pudo guardar tu historial.',
    );
  }

  @override
  Future<void> remove(String entryId) async {
    final (kind, movieId) = parseEntryId(entryId);
    await guardSupabase(
      () => _client.from(table).delete().eq('user_id', userId).eq('movie_id', movieId).eq('kind', kind),
      fallback: 'No se pudo borrar del historial.',
    );
  }

  @override
  Future<void> clear() => guardSupabase(
    () => _client.from(table).delete().eq('user_id', userId),
    fallback: 'No se pudo borrar el historial.',
  );

  /// Fila de la tabla (snake_case) → [HistoryEntry] (camelCase).
  static HistoryEntry fromRow(Map<String, dynamic> row) => HistoryEntry.fromJson({
    'movieId': row['movie_id'],
    'title': row['title'],
    'kind': row['kind'],
    'watchedAt': row['watched_at'],
    'posterUrl': row['poster_url'],
    'backdropUrl': row['backdrop_url'],
    'positionSeconds': row['position_seconds'],
    'durationSeconds': row['duration_seconds'],
  });

  static Map<String, dynamic> toRow(HistoryEntry entry, String userId) => {
    'user_id': userId,
    'movie_id': entry.movieId,
    'kind': entry.kind.name,
    'title': entry.title,
    'poster_url': entry.posterUrl,
    'backdrop_url': entry.backdropUrl,
    'position_seconds': entry.positionSeconds,
    'duration_seconds': entry.durationSeconds,
    'watched_at': entry.watchedAt.toUtc().toIso8601String(),
  };

  /// "movie-10378" → ("movie", 10378). Es el formato de [HistoryEntry.id].
  static (String, int) parseEntryId(String entryId) {
    final dash = entryId.indexOf('-');
    return (entryId.substring(0, dash), int.parse(entryId.substring(dash + 1)));
  }
}
