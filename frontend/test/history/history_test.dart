import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sunplus/core/storage/shared_prefs_provider.dart';
import 'package:sunplus/features/history/data/local_history_repository.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/history/presentation/history_controller.dart';

HistoryEntry entry({
  int movieId = 1,
  WatchKind kind = WatchKind.movie,
  DateTime? watchedAt,
  int position = 0,
  int duration = 0,
}) => HistoryEntry(
  movieId: movieId,
  title: 'Película $movieId',
  kind: kind,
  watchedAt: watchedAt ?? DateTime(2026, 11, 26, 12),
  posterUrl: 'https://image.tmdb.org/t/p/w500/p$movieId.jpg',
  positionSeconds: position,
  durationSeconds: duration,
);

void main() {
  group('HistoryEntry', () {
    test('ida y vuelta por JSON conserva todos los campos', () {
      final original = entry(movieId: 10378, position: 120, duration: 600);
      final copy = HistoryEntry.fromJson(original.toJson());

      expect(copy, original);
      expect(copy.title, original.title);
      expect(copy.posterUrl, original.posterUrl);
      expect(copy.id, 'movie-10378');
    });

    test('progreso, terminado y "continuar viendo"', () {
      expect(entry(position: 300, duration: 600).progress, 0.5);
      expect(entry(position: 300, duration: 600).canResume, isTrue);
      expect(entry(position: 590, duration: 600).isFinished, isTrue);
      expect(entry(position: 590, duration: 600).canResume, isFalse);
      expect(entry(position: 3, duration: 600).canResume, isFalse, reason: 'menos de 5 s no cuenta');
      expect(entry(kind: WatchKind.trailer, position: 30, duration: 120).canResume, isFalse);
      expect(entry().progress, 0, reason: 'duración 0 no divide entre cero');
    });

    test('JSON con tipo desconocido usa "movie" por defecto', () {
      final json = entry().toJson()..['kind'] = 'serie';
      expect(HistoryEntry.fromJson(json).kind, WatchKind.movie);
    });
  });

  group('LocalHistoryRepository', () {
    late LocalHistoryRepository repo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      repo = LocalHistoryRepository(await SharedPreferences.getInstance());
    });

    test('ordena de más reciente a más antiguo', () async {
      await repo.upsert(entry(movieId: 1, watchedAt: DateTime(2026, 1, 1)));
      await repo.upsert(entry(movieId: 2, watchedAt: DateTime(2026, 3, 1)));
      await repo.upsert(entry(movieId: 3, watchedAt: DateTime(2026, 2, 1)));

      expect((await repo.getAll()).map((e) => e.movieId), [2, 3, 1]);
    });

    test('upsert reemplaza la misma película y tipo sin duplicar', () async {
      await repo.upsert(entry(movieId: 1, position: 10, duration: 100));
      await repo.upsert(entry(movieId: 1, position: 50, duration: 100, watchedAt: DateTime(2026, 12)));
      await repo.upsert(entry(movieId: 1, kind: WatchKind.trailer));

      final all = await repo.getAll();
      expect(all, hasLength(2));
      expect(all.firstWhere((e) => e.kind == WatchKind.movie).positionSeconds, 50);
    });

    test('conserva como máximo ${LocalHistoryRepository.maxEntries} entradas (las más recientes)', () async {
      for (var i = 0; i < LocalHistoryRepository.maxEntries + 5; i++) {
        await repo.upsert(entry(movieId: i, watchedAt: DateTime(2026).add(Duration(minutes: i))));
      }
      final all = await repo.getAll();
      expect(all, hasLength(LocalHistoryRepository.maxEntries));
      expect(all.first.movieId, LocalHistoryRepository.maxEntries + 4);
      expect(all.any((e) => e.movieId == 0), isFalse);
    });

    test('remove y clear', () async {
      await repo.upsert(entry(movieId: 1));
      await repo.upsert(entry(movieId: 2));
      await repo.remove('movie-1');
      expect((await repo.getAll()).map((e) => e.movieId), [2]);

      await repo.clear();
      expect(await repo.getAll(), isEmpty);
    });

    test('datos corruptos no rompen la app', () async {
      SharedPreferences.setMockInitialValues({LocalHistoryRepository.storageKey: '{no es json'});
      final corrupted = LocalHistoryRepository(await SharedPreferences.getInstance());
      expect(await corrupted.getAll(), isEmpty);
    });
  });

  group('HistoryController', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
      addTearDown(container.dispose);
    });

    test('record, continuar viendo y posición para retomar', () async {
      final controller = container.read(historyControllerProvider.notifier);
      await container.read(historyControllerProvider.future);

      await controller.record(entry(movieId: 1, position: 300, duration: 600));
      await controller.record(entry(movieId: 2, position: 599, duration: 600));
      await controller.record(entry(movieId: 3, kind: WatchKind.trailer));

      expect(container.read(historyControllerProvider).value, hasLength(3));
      expect(container.read(continueWatchingProvider).map((e) => e.movieId), [1]);
      expect(controller.resumePositionFor(1), const Duration(seconds: 300));
      expect(controller.resumePositionFor(2), isNull, reason: 'ya terminada');

      await controller.remove(entry(movieId: 1));
      expect(container.read(continueWatchingProvider), isEmpty);

      await controller.clear();
      expect(container.read(historyControllerProvider).value, isEmpty);
    });
  });
}
