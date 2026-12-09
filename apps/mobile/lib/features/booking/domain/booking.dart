import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/business/domain/booking_pause.dart';
import 'package:latlong2/latlong.dart';

enum BookingStatus {
  pendingPayment,
  confirmed,
  checkedIn,
  completed,
  cancelled,
  expired,
  noShow;

  static BookingStatus fromDb(String value) => switch (value) {
    'pending_payment' => pendingPayment,
    'confirmed' => confirmed,
    'checked_in' => checkedIn,
    'completed' => completed,
    'cancelled' => cancelled,
    'expired' => expired,
    _ => noShow,
  };

  /// Todavía cuenta: se muestra arriba en "Mis reservas".
  bool get isActive =>
      this == pendingPayment || this == confirmed || this == checkedIn;
}

/// Un extra de la carta, para elegir al reservar.
class MenuItem {
  const MenuItem({
    required this.productId,
    required this.name,
    required this.priceCents,
    required this.category,
    this.photoUrl,
  });

  final String productId;
  final String name;
  final int priceCents;
  final String category;

  /// Foto del extra, si el hostal la puso (parte 8D).
  final String? photoUrl;
}

class QuoteLine {
  const QuoteLine({
    required this.productId,
    required this.name,
    required this.unitPriceCents,
    required this.quantity,
  });

  final String productId;
  final String name;
  final int unitPriceCents;
  final int quantity;

  int get subtotalCents => unitPriceCents * quantity;
}

/// Total calculado por el servidor.
class Quote {
  const Quote({
    required this.roomPriceCents,
    required this.extrasCents,
    required this.totalCents,
    this.lines = const [],
  });

  factory Quote.fromJson(Map<String, dynamic> json) => Quote(
    roomPriceCents: (json['room_price_cents'] as num).toInt(),
    extrasCents: (json['extras_cents'] as num).toInt(),
    totalCents: (json['total_cents'] as num).toInt(),
    lines: [
      for (final e
          in ((json['extras'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
        QuoteLine(
          productId: e['product_id'] as String,
          name: e['name'] as String,
          unitPriceCents: (e['unit_price_cents'] as num).toInt(),
          quantity: (e['quantity'] as num).toInt(),
        ),
    ],
  );

  final int roomPriceCents;
  final int extrasCents;
  final int totalCents;
  final List<QuoteLine> lines;
}

/// Lo que devuelve create_booking.
class CreatedBooking {
  const CreatedBooking({
    required this.bookingId,
    required this.code,
    required this.totalCents,
    this.holdExpiresAt,
  });

  final String bookingId;
  final String code;
  final int totalCents;
  final DateTime? holdExpiresAt;
}

/// Un cobro abierto en el conector activo.
class PaymentSession {
  const PaymentSession({
    required this.paymentId,
    required this.provider,
    required this.amountCents,
    this.holdExpiresAt,
  });

  final String paymentId;
  final String provider;
  final int amountCents;
  final DateTime? holdExpiresAt;

  bool get isDemo => provider == 'demo';
}

/// Una reserva, como la ve su cliente.
class Booking {
  const Booking({
    required this.id,
    required this.code,
    required this.status,
    required this.lodgingId,
    required this.lodgingName,
    required this.address,
    required this.location,
    required this.roomTypeName,
    required this.blockHours,
    required this.arrival,
    required this.departure,
    required this.totalCents,
    this.items = const [],
    this.holdExpiresAt,
    this.paidAt,
    this.refundCents,
    this.receptionPhone,
    this.extensions = const [],
    this.checkedOutAt,
    this.review,
    this.isOffline = false,
  });

  factory Booking.fromJson(Map<String, dynamic> json, {bool offline = false}) {
    final lodging = (json['lodgings'] as Map<String, dynamic>?) ?? const {};
    final refunds = ((json['refunds'] as List?) ?? const [])
        .cast<Map<String, dynamic>>();
    return Booking(
      isOffline: offline,
      id: json['id'] as String,
      code: json['code'] as String,
      status: BookingStatus.fromDb(json['status'] as String),
      lodgingId: json['lodging_id'] as String,
      lodgingName: (lodging['name'] as String?) ?? '',
      address: (lodging['address'] as String?) ?? '',
      location: LatLng(
        (lodging['latitude'] as num?)?.toDouble() ?? 0,
        (lodging['longitude'] as num?)?.toDouble() ?? 0,
      ),
      roomTypeName: switch (json['room_types']) {
        {'name': final String name} => name,
        _ => '',
      },
      blockHours: (json['block_hours'] as num).toInt(),
      arrival: parseLima(json['arrival_at'] as String),
      departure: parseLima(json['departure_at'] as String),
      totalCents: (json['total_cents'] as num).toInt(),
      holdExpiresAt: switch (json['hold_expires_at']) {
        final String v => parseLima(v),
        _ => null,
      },
      paidAt: switch (json['paid_at']) {
        final String v => parseLima(v),
        _ => null,
      },
      receptionPhone: receptionPhoneFrom(lodging['lodging_contacts']),
      checkedOutAt: switch (json['checked_out_at']) {
        final String v => parseLima(v),
        _ => null,
      },
      // Una por reserva: según la versión del servidor llega como objeto o
      // como lista de uno. La copia guardada de antes de la parte 9G no la
      // trae.
      review: switch (json['reviews']) {
        final Map<String, dynamic> r => BookingReview.fromJson(r),
        [final Map<String, dynamic> r, ...] => BookingReview.fromJson(r),
        _ => null,
      },
      extensions: [
        for (final e
            in ((json['booking_extensions'] as List?) ?? const [])
                .cast<Map<String, dynamic>>())
          if (e['status'] == 'paid') BookingExtension.fromJson(e),
      ]..sort((a, b) => a.toBlockHours.compareTo(b.toBlockHours)),
      refundCents: refunds.isEmpty
          ? null
          : refunds.fold<int>(
              0,
              (sum, r) => sum + (r['amount_cents'] as num).toInt(),
            ),
      items: [
        for (final i
            in ((json['booking_items'] as List?) ?? const [])
                .cast<Map<String, dynamic>>())
          QuoteLine(
            productId: i['product_id'] as String,
            name: i['name'] as String,
            unitPriceCents: (i['unit_price_cents'] as num).toInt(),
            quantity: (i['quantity'] as num).toInt(),
          ),
      ],
    );
  }

  final String id;
  final String code;
  final BookingStatus status;
  final String lodgingId;
  final String lodgingName;
  final String address;
  final LatLng location;
  final String roomTypeName;
  final int blockHours;
  final DateTime arrival;
  final DateTime departure;
  final int totalCents;
  final List<QuoteLine> items;
  final DateTime? holdExpiresAt;
  final DateTime? paidAt;
  final int? refundCents;

  /// Teléfono de recepción (parte 9C), en formato +51. El servidor solo lo
  /// entrega mientras la reserva está pagada o en curso.
  final String? receptionPhone;

  /// Horas agregadas y pagadas durante la estadía (parte 9D). El total y la
  /// hora de salida ya las incluyen.
  final List<BookingExtension> extensions;

  /// Cuándo registró la salida recepción, o la salida automática.
  final DateTime? checkedOutAt;

  /// La calificación del cliente, si ya calificó (parte 9G).
  final BookingReview? review;

  /// Viene de la copia guardada en el teléfono, sin conexión: puede no estar
  /// al día y no se puede cancelar desde aquí.
  final bool isOffline;

  /// Días después de la salida en los que se puede calificar. El servidor
  /// aplica la misma regla.
  static const reviewDays = 14;

  /// Hasta cuándo se puede calificar o cambiar la calificación.
  DateTime get reviewDeadline =>
      (checkedOutAt ?? departure).add(const Duration(days: reviewDays));

  /// La estadía terminó hace menos de 14 días y hay conexión.
  bool canReview(DateTime now) =>
      status == BookingStatus.completed &&
      !isOffline &&
      !now.isAfter(reviewDeadline);

  /// La regla de reembolso del servidor, para avisar antes de cancelar.
  bool canCancelWithRefund(DateTime now) {
    if (status == BookingStatus.pendingPayment) return true;
    if (status != BookingStatus.confirmed) return false;
    final deadline = arrival.subtract(const Duration(hours: 1));
    if (!now.isAfter(deadline)) return true;
    final paid = paidAt;
    return paid != null &&
        paid.isAfter(deadline) &&
        !now.isAfter(paid.add(const Duration(minutes: 5)));
  }

  /// Columnas que pide la app.
  static const columns =
      'id, code, status, lodging_id, block_hours, arrival_at, departure_at, '
      'total_cents, hold_expires_at, paid_at, checked_out_at, '
      'lodgings(name, address, latitude, longitude, '
      'lodging_contacts(reception_phone)), room_types(name), '
      'booking_items(product_id, name, unit_price_cents, quantity), '
      'refunds(amount_cents), '
      'booking_extensions(from_block_hours, to_block_hours, amount_cents, status), '
      'reviews(rating, comment, hidden_at)';
}

/// La calificación que el cliente dejó para su estadía (parte 9G).
class BookingReview {
  const BookingReview({
    required this.rating,
    this.comment = '',
    this.isHidden = false,
  });

  factory BookingReview.fromJson(Map<String, dynamic> json) => BookingReview(
    rating: (json['rating'] as num).toInt(),
    comment: (json['comment'] as String?) ?? '',
    isHidden: json['hidden_at'] != null,
  );

  /// De 1 a 5 estrellas.
  final int rating;
  final String comment;

  /// El administrador la ocultó: no se publica ni cuenta en el promedio.
  final bool isHidden;
}

/// Horas agregadas y pagadas durante una estadía (parte 9D).
class BookingExtension {
  const BookingExtension({
    required this.fromBlockHours,
    required this.toBlockHours,
    required this.amountCents,
  });

  factory BookingExtension.fromJson(Map<String, dynamic> json) =>
      BookingExtension(
        fromBlockHours: (json['from_block_hours'] as num).toInt(),
        toBlockHours: (json['to_block_hours'] as num).toInt(),
        amountCents: (json['amount_cents'] as num).toInt(),
      );

  final int fromBlockHours;
  final int toBlockHours;
  final int amountCents;
}

/// Un bloque más largo que se puede pedir durante la estadía, con lo que
/// falta pagar. Lo calcula el servidor (parte 9D).
class ExtensionOption {
  const ExtensionOption({
    required this.blockHours,
    required this.extraHours,
    required this.priceCents,
    required this.departure,
    required this.isAvailable,
  });

  factory ExtensionOption.fromJson(Map<String, dynamic> json) =>
      ExtensionOption(
        blockHours: (json['block_hours'] as num).toInt(),
        extraHours: (json['extra_hours'] as num).toInt(),
        priceCents: (json['price_cents'] as num).toInt(),
        departure: parseLima(json['departure_at'] as String),
        isAvailable: json['is_available'] as bool,
      );

  final int blockHours;
  final int extraHours;
  final int priceCents;

  /// La nueva hora de salida, en hora de Lima.
  final DateTime departure;

  /// Falso si el cuarto ya está ocupado en ese tiempo.
  final bool isAvailable;
}
