import 'package:alpaso/core/time/lima_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('un instante del servidor se lee en hora de Lima', () {
    // 23:23 en Greenwich son las 18:23 en Lima (reporte local de la etapa 4).
    final wall = parseLima('2026-11-19T23:23:00Z');
    expect(
      [wall.year, wall.month, wall.day, wall.hour, wall.minute],
      [2026, 11, 19, 18, 23],
    );
  });

  test('cambia de día cuando en Greenwich ya es mañana', () {
    final wall = parseLima('2026-11-20T02:00:00+00:00');
    expect([wall.day, wall.hour], [19, 21]);
  });

  test('una hora de Lima se envía como el instante correcto', () {
    expect(
      limaToIso(DateTime(2026, 11, 19, 18, 23)),
      '2026-11-19T23:23:00.000Z',
    );
  });

  test('ida y vuelta sin perder minutos', () {
    final wall = DateTime(2026, 12, 31, 22, 45);
    expect(limaWallClock(limaToUtc(wall)), wall);
  });
}
