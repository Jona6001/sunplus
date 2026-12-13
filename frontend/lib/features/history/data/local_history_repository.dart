import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/domain/history_repository.dart';

/// Historial guardado en el dispositivo (JSON en SharedPreferences).
/// Se usa como invitado; al iniciar sesión se sube a Supabase.
class LocalHistoryRepository implements HistoryRepository {
  LocalHistoryRepository(this._prefs);

  static const storageKey = 'sunplus.history.v1';
  static const maxEntries = 100;

  final SharedPreferences _prefs;

  @override
  Future<List<HistoryEntry>> getAll() async => _read();

  @override
  Future<void> upsert(HistoryEntry entry) async {
    final entries = _read()
      ..removeWhere((e) => e.id == entry.id)
      ..add(entry);
    await _write(entries);
  }

  @override
  Future<void> upsertAll(List<HistoryEntry> entries) async {
    final ids = entries.map((e) => e.id).toSet();
    await _write(_read()..removeWhere((e) => ids.contains(e.id))..addAll(entries));
  }

  @override
  Future<void> remove(String entryId) async {
    await _write(_read()..removeWhere((e) => e.id == entryId));
  }

  @override
  Future<void> clear() => _prefs.remove(storageKey);

  List<HistoryEntry> _read() {
    final raw = _prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return _sorted(decoded.whereType<Map<String, dynamic>>().map(HistoryEntry.fromJson).toList());
    } catch (_) {
      // Datos corruptos: mejor empezar de cero que romper la app.
      return [];
    }
  }

  Future<void> _write(List<HistoryEntry> entries) {
    final trimmed = _sorted(entries).take(maxEntries).map((e) => e.toJson()).toList();
    return _prefs.setString(storageKey, jsonEncode(trimmed));
  }

  static List<HistoryEntry> _sorted(List<HistoryEntry> entries) =>
      entries..sort((a, b) => b.watchedAt.compareTo(a.watchedAt));
}
