import 'package:flutter/foundation.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';

/// Niveles del score, de menor a mayor. Su ícono lo decide la capa de
/// presentación (`levelIcon`).
enum ScoreLevel {
  spectator('Espectador', 0),
  fan('Aficionado', 100),
  cinephile('Cinéfilo', 250),
  critic('Crítico', 500),
  legend('Leyenda SunPlus', 1000);

  const ScoreLevel(this.label, this.minPoints);

  final String label;
  final int minPoints;
}

/// Puntaje según cuánto contenido ha visto el usuario: minutos de película,
/// películas terminadas, tráileres y funciones de cine compradas.
@immutable
class ViewerScore {
  const ViewerScore({
    this.secondsWatched = 0,
    this.moviesFinished = 0,
    this.trailersWatched = 0,
    this.showsBooked = 0,
  });

  /// Calcula el score a partir del historial y las compras.
  factory ViewerScore.from({required List<HistoryEntry> history, List<Order> orders = const []}) {
    var seconds = 0;
    var finished = 0;
    var trailers = 0;
    for (final entry in history) {
      switch (entry.kind) {
        case WatchKind.movie:
          seconds += entry.isFinished ? entry.durationSeconds : entry.positionSeconds;
          if (entry.isFinished) finished++;
        case WatchKind.trailer:
          trailers++;
      }
    }
    return ViewerScore(
      secondsWatched: seconds,
      moviesFinished: finished,
      trailersWatched: trailers,
      showsBooked: orders.where((o) => o.hasTickets).length,
    );
  }

  static const pointsPerMinute = 1;
  static const finishedBonus = 50;
  static const pointsPerTrailer = 10;
  static const pointsPerShow = 40;

  static const levels = ScoreLevel.values;

  final int secondsWatched;
  final int moviesFinished;
  final int trailersWatched;
  final int showsBooked;

  int get minutesWatched => secondsWatched ~/ 60;

  int get points =>
      minutesWatched * pointsPerMinute +
      moviesFinished * finishedBonus +
      trailersWatched * pointsPerTrailer +
      showsBooked * pointsPerShow;

  ScoreLevel get level => levels.lastWhere((l) => points >= l.minPoints);

  /// null si ya está en el nivel más alto.
  ScoreLevel? get nextLevel => levels.where((l) => l.minPoints > points).firstOrNull;

  int get pointsToNextLevel => (nextLevel?.minPoints ?? points) - points;

  /// Avance dentro del nivel actual, de 0 a 1 (1 en el nivel máximo).
  double get progressToNextLevel {
    final next = nextLevel;
    if (next == null) return 1;
    final span = next.minPoints - level.minPoints;
    return ((points - level.minPoints) / span).clamp(0.0, 1.0);
  }
}
