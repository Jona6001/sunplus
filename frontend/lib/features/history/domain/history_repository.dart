import 'package:sunplus/features/history/domain/history_entry.dart';

/// Contrato del historial.
///
/// Invitado: `LocalHistoryRepository` (en el dispositivo).
/// Con sesión: `SupabaseHistoryRepository` (tabla `watch_history`).
/// `historyRepositoryProvider` elige uno u otro; la UI no cambia.
abstract interface class HistoryRepository {
  /// Entradas ordenadas de la más reciente a la más antigua.
  Future<List<HistoryEntry>> getAll();

  /// Inserta o reemplaza la entrada con el mismo [HistoryEntry.id].
  Future<void> upsert(HistoryEntry entry);

  /// Como [upsert], para varias entradas a la vez.
  Future<void> upsertAll(List<HistoryEntry> entries);

  Future<void> remove(String entryId);

  Future<void> clear();
}
