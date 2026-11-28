/// Horas de Lima, sin importar la zona horaria del teléfono.
///
/// `docs/ESTRUCTURA.md` (6.1): todas las horas se manejan en horario de Lima.
/// Perú usa UTC−5 todo el año, sin horario de verano desde 1994, así que no
/// hace falta una base de datos de zonas horarias.
///
/// Dentro de la app, una hora es la **hora de pared de Lima**: un `DateTime`
/// cuyos campos (día, hora, minuto) son los que marca un reloj en Lima. Solo
/// al hablar con el servidor se convierte a un instante real.
library;

const Duration limaOffset = Duration(hours: -5);

/// La hora de pared de Lima de un instante.
DateTime limaWallClock(DateTime instant) {
  final t = instant.toUtc().add(limaOffset);
  return DateTime(
    t.year,
    t.month,
    t.day,
    t.hour,
    t.minute,
    t.second,
    t.millisecond,
  );
}

/// La hora que marca ahora un reloj en Lima.
DateTime limaNow() => limaWallClock(DateTime.now());

/// Una fecha del servidor (ISO 8601 con zona) como hora de pared de Lima.
DateTime parseLima(String iso) => limaWallClock(DateTime.parse(iso));

/// El instante real, en UTC, de una hora de pared de Lima.
DateTime limaToUtc(DateTime wallClock) => DateTime.utc(
  wallClock.year,
  wallClock.month,
  wallClock.day,
  wallClock.hour,
  wallClock.minute,
  wallClock.second,
  wallClock.millisecond,
).subtract(limaOffset);

/// Para enviar al servidor.
String limaToIso(DateTime wallClock) => limaToUtc(wallClock).toIso8601String();
