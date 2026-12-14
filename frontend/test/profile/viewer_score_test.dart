import 'package:flutter_test/flutter_test.dart';
import 'package:sunplus/features/cinema/domain/order.dart';
import 'package:sunplus/features/history/domain/history_entry.dart';
import 'package:sunplus/features/profile/domain/viewer_score.dart';

HistoryEntry watched(int movieId, {WatchKind kind = WatchKind.movie, int position = 0, int duration = 0}) =>
    HistoryEntry(
      movieId: movieId,
      title: 'Película $movieId',
      kind: kind,
      watchedAt: DateTime(2026, 12, 1),
      positionSeconds: position,
      durationSeconds: duration,
    );

Order ticket(String code) =>
    Order(id: code, code: code, createdAt: DateTime(2026, 12, 1), total: 97, seats: const ['A1'], startsAt: DateTime(2026, 12, 2));

void main() {
  test('sin actividad: 0 puntos, nivel Espectador', () {
    final score = ViewerScore.from(history: const []);
    expect(score.points, 0);
    expect(score.level, ScoreLevel.spectator);
    expect(score.level.label, 'Espectador');
    expect(score.nextLevel, ScoreLevel.fan);
    expect(score.pointsToNextLevel, 100);
    expect(score.progressToNextLevel, 0);
  });

  test('minutos, película terminada, tráileres y funciones', () {
    final score = ViewerScore.from(
      history: [
        watched(1, position: 596, duration: 600), // terminada: 10 min + bono
        watched(2, position: 300, duration: 1200), // 5 min
        watched(3, kind: WatchKind.trailer),
        watched(4, kind: WatchKind.trailer),
      ],
      orders: [
        ticket('SP-1'),
        Order(id: 'x', code: 'SP-2', createdAt: DateTime(2026, 12, 1), total: 35), // solo dulcería: no cuenta
      ],
    );

    expect(score.minutesWatched, 15);
    expect(score.moviesFinished, 1);
    expect(score.trailersWatched, 2);
    expect(score.showsBooked, 1);
    expect(score.points, 15 + ViewerScore.finishedBonus + 2 * ViewerScore.pointsPerTrailer + ViewerScore.pointsPerShow);
    expect(score.points, 125);
    expect(score.level, ScoreLevel.fan);
    expect(score.progressToNextLevel, closeTo(25 / 150, 1e-9));
  });

  test('nivel máximo', () {
    const score = ViewerScore(secondsWatched: 60 * 2000);
    expect(score.level, ScoreLevel.legend);
    expect(score.nextLevel, isNull);
    expect(score.progressToNextLevel, 1);
    expect(score.pointsToNextLevel, 0);
  });

  test('los niveles están ordenados y empiezan en 0', () {
    expect(ViewerScore.levels.first.minPoints, 0);
    final mins = ViewerScore.levels.map((l) => l.minPoints).toList();
    expect(mins, [...mins]..sort());
  });
}
