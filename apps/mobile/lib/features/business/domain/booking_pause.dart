import 'package:alpaso/core/time/lima_time.dart';

/// Si el hostal dejó de recibir reservas (parte 9C). Lo deciden el dueño o
/// un recepcionista; el servidor lo aplica en la búsqueda y al reservar.
class BookingPause {
  const BookingPause({this.pausedAt, this.pausedUntil});

  /// Lee `bookings_paused_at` y `bookings_paused_until` de `lodgings`.
  factory BookingPause.fromJson(Map<String, dynamic> json) => BookingPause(
    pausedAt: switch (json['bookings_paused_at']) {
      final String v => parseLima(v),
      _ => null,
    },
    pausedUntil: switch (json['bookings_paused_until']) {
      final String v => parseLima(v),
      _ => null,
    },
  );

  static const open = BookingPause();

  /// Desde cuándo, en hora de Lima. Nulo: abierto.
  final DateTime? pausedAt;

  /// Hasta cuándo, en hora de Lima. Nulo: hasta volver a abrir.
  final DateTime? pausedUntil;

  /// Si está pausado a la hora [now] (de Lima). Una pausa con hora que ya
  /// pasó no cuenta, igual que en el servidor.
  bool isActive(DateTime now) =>
      pausedAt != null && (pausedUntil == null || pausedUntil!.isAfter(now));
}

/// Celular peruano o fijo de Lima, en formato internacional, igual que
/// `private.normalize_pe_phone` en el servidor. Nulo si no es ninguno.
String? normalizeReceptionPhone(String input) {
  final d = input.replaceAll(RegExp('[^0-9]'), '');
  if (RegExp(r'^9\d{8}$').hasMatch(d)) return '+51$d';
  if (RegExp(r'^519\d{8}$').hasMatch(d)) return '+$d';
  if (RegExp(r'^01\d{7}$').hasMatch(d)) return '+511${d.substring(2)}';
  if (RegExp(r'^1\d{7}$').hasMatch(d)) return '+51$d';
  if (RegExp(r'^511\d{7}$').hasMatch(d)) return '+$d';
  return null;
}

/// Un número guardado (+51...) como se escribe en Perú: "987 654 321" o
/// "(01) 234 5678".
String displayPhone(String e164) {
  final d = e164.replaceFirst('+51', '');
  if (d.length == 9) {
    return '${d.substring(0, 3)} ${d.substring(3, 6)} ${d.substring(6)}';
  }
  if (d.length == 8 && d.startsWith('1')) {
    return '(01) ${d.substring(1, 4)} ${d.substring(4)}';
  }
  return e164;
}

/// Si el número es un celular, al que se puede escribir por WhatsApp.
bool isMobilePhone(String e164) => RegExp(r'^\+519\d{8}$').hasMatch(e164);

/// El teléfono de recepción dentro de una consulta que trae
/// `lodging_contacts(reception_phone)`. PostgREST lo entrega como objeto
/// (relación uno a uno) o, en versiones antiguas, como lista. Nulo si el
/// hostal no lo puso o si quien consulta no puede verlo.
String? receptionPhoneFrom(Object? contacts) => switch (contacts) {
  {'reception_phone': final String phone} => phone,
  [{'reception_phone': final String phone}, ...] => phone,
  _ => null,
};
