import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/storage/shared_prefs_provider.dart';
import 'package:sunplus/features/history/data/local_history_repository.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/domain/history_repository.dart';

/// Punto único para cambiar a Supabase:
/// `return SupabaseHistoryRepository(Supabase.instance.client);`
final historyRepositoryProvider = Provider<HistoryRepository>(
  (ref) => LocalHistoryRepository(ref.watch(sharedPreferencesProvider)),
);

final historyControllerProvider = AsyncNotifierProvider<HistoryController, List<HistoryEntry>>(
  HistoryController.new,
);

/// Películas empezadas y sin terminar (fila "Continuar viendo").
final continueWatchingProvider = Provider<List<HistoryEntry>>(
  (ref) => ref.watch(historyControllerProvider).value?.where((e) => e.canResume).toList() ?? const [],
);

class HistoryController extends AsyncNotifier<List<HistoryEntry>> {
  HistoryRepository get _repository => ref.read(historyRepositoryProvider);

  @override
  Future<List<HistoryEntry>> build() => ref.watch(historyRepositoryProvider).getAll();

  Future<void> record(HistoryEntry entry) async {
    await _repository.upsert(entry);
    await _reload();
  }

  Future<void> remove(HistoryEntry entry) async {
    // Optimista y síncrono: `Dismissible` exige que el elemento salga de la
    // lista en el mismo frame en que se descarta.
    final current = state.value;
    if (current != null) state = AsyncData([for (final e in current) if (e.id != entry.id) e]);
    await _repository.remove(entry.id);
    await _reload();
  }

  Future<void> clear() async {
    await _repository.clear();
    await _reload();
  }

  HistoryEntry? entryFor(int movieId, WatchKind kind) {
    for (final entry in state.value ?? const <HistoryEntry>[]) {
      if (entry.movieId == movieId && entry.kind == kind) return entry;
    }
    return null;
  }

  /// Dónde retomar una película, o null si no hay progreso útil.
  Duration? resumePositionFor(int movieId) {
    final entry = entryFor(movieId, WatchKind.movie);
    return entry != null && entry.canResume ? Duration(seconds: entry.positionSeconds) : null;
  }

  Future<void> _reload() async {
    if (!ref.mounted) return;
    final entries = await _repository.getAll();
    if (ref.mounted) state = AsyncData(entries);
  }
}
