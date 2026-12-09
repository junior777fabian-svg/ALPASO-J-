import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:latlong2/latlong.dart';

/// Reservas en memoria, con las reglas del servidor que prueban las
/// pantallas.
class FakeBookingServer implements BookingRepository {
  FakeBookingServer({DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime(2026, 11, 19, 20));

  final DateTime Function() _clock;
  final bookings = <String, Booking>{};
  final menus = <String, List<MenuItem>>{};
  final payments = <String, String>{}; // pago → reserva
  final idempotencyKeys = <String>[];
  int roomPriceCents = 4500;

  /// Parte 9D: bloques que se ofrecen por reserva, y lo pedido.
  final offeredExtensions = <String, List<ExtensionOption>>{};
  final extensionRequests = <(String bookingId, int blockHours)>[];
  final _extensions = <String, (String bookingId, ExtensionOption option)>{};
  final _extensionPayments = <String, String>{}; // pago → pedido
  int forgotOfflineCopy = 0;
  BookingFailureReason? nextFailure;

  /// Parte 9G: calificaciones enviadas.
  final reviews = <(String bookingId, int rating, String comment)>[];

  /// Lo que hace el servidor al cobrar, como dejar el aviso de la reserva.
  void Function()? onPaid;
  int _ids = 0;

  void _maybeFail() {
    final reason = nextFailure;
    if (reason != null) {
      nextFailure = null;
      throw BookingFailure(reason, 'falla de prueba');
    }
  }

  /// Una reserva ya existente.
  Booking seed({
    BookingStatus status = BookingStatus.confirmed,
    DateTime? arrival,
    DateTime? paidAt,
    String lodgingName = 'Hostal Sol',
    bool offline = false,
    String? receptionPhone,
    DateTime? checkedOutAt,
    BookingReview? review,
  }) {
    final at = arrival ?? _clock().add(const Duration(hours: 3));
    final booking = Booking(
      id: 'b${_ids++}',
      code: 'K7X9QA',
      status: status,
      lodgingId: 'l1',
      lodgingName: lodgingName,
      address: 'Av. Larco 123',
      location: const LatLng(-12.12, -77.03),
      roomTypeName: 'Suite',
      blockHours: 4,
      arrival: at,
      departure: at.add(const Duration(hours: 4)),
      totalCents: 4500,
      paidAt: paidAt ?? (status == BookingStatus.confirmed ? _clock() : null),
      receptionPhone: receptionPhone,
      checkedOutAt: checkedOutAt,
      review: review,
      isOffline: offline,
    );
    bookings[booking.id] = booking;
    return booking;
  }

  Booking _with(Booking b, BookingStatus status, {int? refund}) => Booking(
    id: b.id,
    code: b.code,
    status: status,
    lodgingId: b.lodgingId,
    lodgingName: b.lodgingName,
    address: b.address,
    location: b.location,
    roomTypeName: b.roomTypeName,
    blockHours: b.blockHours,
    arrival: b.arrival,
    departure: b.departure,
    totalCents: b.totalCents,
    items: b.items,
    paidAt: status == BookingStatus.confirmed ? _clock() : b.paidAt,
    holdExpiresAt: b.holdExpiresAt,
    refundCents: refund ?? b.refundCents,
    receptionPhone: b.receptionPhone,
    extensions: b.extensions,
    checkedOutAt: b.checkedOutAt,
    review: b.review,
  );

  Quote _quote(String lodgingId, Map<String, int> items) {
    final menu = menus[lodgingId] ?? const <MenuItem>[];
    final lines = [
      for (final e in items.entries)
        if (e.value > 0)
          QuoteLine(
            productId: e.key,
            name: menu.firstWhere((m) => m.productId == e.key).name,
            unitPriceCents: menu
                .firstWhere((m) => m.productId == e.key)
                .priceCents,
            quantity: e.value,
          ),
    ];
    final extras = lines.fold<int>(0, (s, l) => s + l.subtotalCents);
    return Quote(
      roomPriceCents: roomPriceCents,
      extrasCents: extras,
      totalCents: roomPriceCents + extras,
      lines: lines,
    );
  }

  @override
  Future<List<MenuItem>> menu(String lodgingId) async =>
      menus[lodgingId] ?? const [];

  @override
  Future<Quote> quote({
    required String roomTypeId,
    required DateTime arrival,
    required int blockHours,
    required Map<String, int> items,
  }) async => _quote('l1', items);

  @override
  Future<CreatedBooking> create({
    required String roomTypeId,
    required DateTime arrival,
    required int blockHours,
    required Map<String, int> items,
    required String idempotencyKey,
  }) async {
    _maybeFail();
    idempotencyKeys.add(idempotencyKey);
    final quote = _quote('l1', items);
    final booking = Booking(
      id: 'b${_ids++}',
      code: 'K7X9QA',
      status: BookingStatus.pendingPayment,
      lodgingId: 'l1',
      lodgingName: 'Hostal Sol',
      address: 'Av. Larco 123',
      location: const LatLng(-12.12, -77.03),
      roomTypeName: 'Suite',
      blockHours: blockHours,
      arrival: arrival,
      departure: arrival.add(Duration(hours: blockHours)),
      totalCents: quote.totalCents,
      items: quote.lines,
      holdExpiresAt: _clock().add(const Duration(minutes: 10)),
    );
    bookings[booking.id] = booking;
    return CreatedBooking(
      bookingId: booking.id,
      code: booking.code,
      totalCents: booking.totalCents,
      holdExpiresAt: booking.holdExpiresAt,
    );
  }

  @override
  Future<PaymentSession> startPayment(String bookingId) async {
    _maybeFail();
    final booking = bookings[bookingId]!;
    final id = 'pay${_ids++}';
    payments[id] = bookingId;
    return PaymentSession(
      paymentId: id,
      provider: 'demo',
      amountCents: booking.totalCents,
      holdExpiresAt: booking.holdExpiresAt,
    );
  }

  @override
  Future<List<ExtensionOption>> extensionOptions(String bookingId) async {
    _maybeFail();
    return offeredExtensions[bookingId] ?? const [];
  }

  @override
  Future<String> requestExtension({
    required String bookingId,
    required int blockHours,
    required String idempotencyKey,
  }) async {
    _maybeFail();
    final option = (offeredExtensions[bookingId] ?? const <ExtensionOption>[])
        .where((o) => o.blockHours == blockHours)
        .firstOrNull;
    if (option == null) {
      throw const BookingFailure(BookingFailureReason.extensionNotAvailable);
    }
    if (!option.isAvailable) {
      throw const BookingFailure(BookingFailureReason.noRoomAvailable);
    }
    extensionRequests.add((bookingId, blockHours));
    final id = 'ext${_ids++}';
    _extensions[id] = (bookingId, option);
    return id;
  }

  @override
  Future<PaymentSession> startExtensionPayment(String extensionId) async {
    _maybeFail();
    final (bookingId, option) = _extensions[extensionId]!;
    final id = 'pay${_ids++}';
    payments[id] = bookingId;
    _extensionPayments[id] = extensionId;
    return PaymentSession(
      paymentId: id,
      provider: 'demo',
      amountCents: option.priceCents,
      holdExpiresAt: _clock().add(const Duration(minutes: 10)),
    );
  }

  /// La reserva con las horas pagadas, como la deja el servidor.
  Booking _extended(Booking b, ExtensionOption o) => Booking(
    id: b.id,
    code: b.code,
    status: b.status,
    lodgingId: b.lodgingId,
    lodgingName: b.lodgingName,
    address: b.address,
    location: b.location,
    roomTypeName: b.roomTypeName,
    blockHours: o.blockHours,
    arrival: b.arrival,
    departure: o.departure,
    totalCents: b.totalCents + o.priceCents,
    items: b.items,
    paidAt: b.paidAt,
    refundCents: b.refundCents,
    receptionPhone: b.receptionPhone,
    extensions: [
      ...b.extensions,
      BookingExtension(
        fromBlockHours: b.blockHours,
        toBlockHours: o.blockHours,
        amountCents: o.priceCents,
      ),
    ],
  );

  @override
  Future<void> submitReview({
    required String bookingId,
    required int rating,
    required String comment,
  }) async {
    _maybeFail();
    final b = bookings[bookingId]!;
    if (b.status != BookingStatus.completed) {
      throw const BookingFailure(BookingFailureReason.invalidStatus);
    }
    if (!b.canReview(_clock())) {
      throw const BookingFailure(BookingFailureReason.reviewWindowClosed);
    }
    reviews.add((bookingId, rating, comment.trim()));
    bookings[bookingId] = Booking(
      id: b.id,
      code: b.code,
      status: b.status,
      lodgingId: b.lodgingId,
      lodgingName: b.lodgingName,
      address: b.address,
      location: b.location,
      roomTypeName: b.roomTypeName,
      blockHours: b.blockHours,
      arrival: b.arrival,
      departure: b.departure,
      totalCents: b.totalCents,
      items: b.items,
      paidAt: b.paidAt,
      refundCents: b.refundCents,
      extensions: b.extensions,
      checkedOutAt: b.checkedOutAt,
      review: BookingReview(rating: rating, comment: comment.trim()),
    );
  }

  @override
  Future<String> completeDemoPayment(
    String paymentId, {
    required bool approved,
  }) async {
    _maybeFail();
    if (!approved) return 'failed';
    if (_extensionPayments[paymentId] case final String extensionId) {
      final (bookingId, option) = _extensions[extensionId]!;
      bookings[bookingId] = _extended(bookings[bookingId]!, option);
      return 'paid';
    }
    final id = payments[paymentId]!;
    bookings[id] = _with(bookings[id]!, BookingStatus.confirmed);
    onPaid?.call();
    return 'paid';
  }

  @override
  Future<Booking> booking(String id) async {
    _maybeFail();
    return bookings[id]!;
  }

  @override
  Future<List<Booking>> myBookings() async {
    _maybeFail();
    return bookings.values.toList().reversed.toList();
  }

  @override
  Future<int> cancel(String bookingId, {String reason = ''}) async {
    _maybeFail();
    final b = bookings[bookingId]!;
    if (b.status == BookingStatus.confirmed &&
        !b.canCancelWithRefund(_clock())) {
      throw const BookingFailure(BookingFailureReason.cancelWindowClosed);
    }
    final refund = b.status == BookingStatus.confirmed ? b.totalCents : 0;
    bookings[bookingId] = _with(
      b,
      BookingStatus.cancelled,
      refund: refund == 0 ? null : refund,
    );
    return refund;
  }

  @override
  Future<void> forgetOfflineCopy() async => forgotOfflineCopy++;
}
