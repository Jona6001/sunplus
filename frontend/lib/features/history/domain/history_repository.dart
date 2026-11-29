import 'package:sunplus/features/history/domain/history_entry.dart';

/// Contrato del historial.
///
/// Hoy: [LocalHistoryRepository] (en el dispositivo).
/// Con Supabase: crear `SupabaseHistoryRepository` que implemente esto y
/// cambiar `historyRepositoryProvider`. La UI no necesita cambios.
abstract interface class HistoryRepository {
  /// Entradas ordenadas de la más reciente a la más antigua.
  Future<List<HistoryEntry>> getAll();

  /// Inserta o reemplaza la entrada con el mismo [HistoryEntry.id].
  Future<void> upsert(HistoryEntry entry);

  Future<void> remove(String entryId);

  Future<void> clear();
}
