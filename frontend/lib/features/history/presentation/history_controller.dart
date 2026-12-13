import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sunplus/core/storage/shared_prefs_provider.dart';
import 'package:sunplus/core/supabase/supabase_setup.dart';
import 'package:sunplus/features/auth/presentation/auth_providers.dart';
import 'package:sunplus/features/history/data/local_history_repository.dart';
import 'package:sunplus/features/history/data/supabase_history_repository.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/domain/history_repository.dart';

/// Historial del dispositivo (modo invitado).
final localHistoryRepositoryProvider = Provider<LocalHistoryRepository>(
  (ref) => LocalHistoryRepository(ref.watch(sharedPreferencesProvider)),
);

/// Con sesión → Supabase; invitado → dispositivo. Cambia solo al iniciar o
/// cerrar sesión, y el controlador se reconstruye con el nuevo repositorio.
final historyRepositoryProvider = Provider<HistoryRepository>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final userId = ref.watch(currentUserIdProvider);
  if (client != null && userId != null) return SupabaseHistoryRepository(client, userId: userId);
  return ref.watch(localHistoryRepositoryProvider);
});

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
  Future<List<HistoryEntry>> build() async {
    final repository = ref.watch(historyRepositoryProvider);
    final local = ref.read(localHistoryRepositoryProvider);
    if (!identical(repository, local)) await _importGuestHistory(repository, local);
    return repository.getAll();
  }

  /// Al iniciar sesión, sube lo que se vio como invitado (sin pisar entradas
  /// más recientes de la nube) y lo borra del dispositivo.
  Future<void> _importGuestHistory(HistoryRepository cloud, LocalHistoryRepository local) async {
    final pending = await local.getAll();
    if (pending.isEmpty) return;
    try {
      final existing = {for (final e in await cloud.getAll()) e.id: e};
      final newer = pending.where((e) {
        final current = existing[e.id];
        return current == null || e.watchedAt.isAfter(current.watchedAt);
      }).toList();
      await cloud.upsertAll(newer);
      await local.clear();
    } catch (error) {
      // Se reintenta la próxima vez; no debe impedir cargar el historial.
      debugPrint('No se pudo subir el historial de invitado: $error');
    }
  }

  /// Guarda progreso. Actualiza la lista al instante y luego persiste; un
  /// fallo de red no interrumpe la reproducción.
  Future<void> record(HistoryEntry entry) async {
    final current = state.value;
    if (current != null) {
      final updated = [for (final e in current) if (e.id != entry.id) e, entry]
        ..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
      state = AsyncData(updated);
    }
    try {
      await _repository.upsert(entry);
      if (current == null) await _reload();
    } catch (error) {
      debugPrint('No se pudo guardar el historial: $error');
    }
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
