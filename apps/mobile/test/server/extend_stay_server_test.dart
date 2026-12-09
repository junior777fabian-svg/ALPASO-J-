@Tags(['server'])
library;

import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/data/earnings_repository.dart';
import 'package:alpaso/features/business/data/reception_repository.dart';
import 'package:alpaso/features/business/domain/offer.dart';
import 'package:alpaso/features/notifications/data/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

Matcher _failsWith(BookingFailureReason reason) =>
    throwsA(isA<BookingFailure>().having((f) => f.reason, 'reason', reason));

void main() {
  final run = DateTime.now().microsecondsSinceEpoch;

  group(
    'agregar horas contra el servidor',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient admin;
      late SupabaseClient owner;
      late SupabaseClient ana;
      late SupabaseClient beto;
      late SupabaseBookingRepository anaBookings;
      late String lodgingId;
      late String roomTypeId;
      late String bookingId;
      late String code;

      setUpAll(() async {
        SharedPreferences.setMockInitialValues({});
        admin = phone(secretKey);
        owner = await adultAccount('duena.horas.$run@example.test');
        ana = await adultAccount('ana.horas.$run@example.test');
        beto = await adultAccount('beto.horas.$run@example.test');
        final ids = await publishLodging(
          owner: owner,
          admin: admin,
          name: 'Hostal Horas $run',
          spot: const LatLng(-12.37, -76.87),
          roomType: const RoomTypeDraft(
            name: 'Simple',
            rates: {4: 4000, 6: 5500, 12: 9000},
            rooms: ['301'],
          ),
        );
        lodgingId = ids.lodgingId;
        roomTypeId = ids.roomTypeId;

        // Ana reserva 4 horas para dentro de 5 minutos y paga.
        anaBookings = SupabaseBookingRepository(ana);
        final created = await anaBookings.create(
          roomTypeId: roomTypeId,
          arrival: limaNow().add(const Duration(minutes: 5)),
          blockHours: 4,
          items: const {},
          idempotencyKey: newIdempotencyKey(),
        );
        bookingId = created.bookingId;
        code = created.code;
        final session = await anaBookings.startPayment(bookingId);
        await anaBookings.completeDemoPayment(
          session.paymentId,
          approved: true,
        );
      });

      tearDownAll(() async {
        for (final c in [admin, owner, ana, beto]) {
          await c.dispose();
        }
      });

      test('antes de entrar no se pueden agregar horas', () async {
        await expectLater(
          anaBookings.extensionOptions(bookingId),
          _failsWith(BookingFailureReason.invalidStatus),
        );
      });

      test('otra persona no ve las opciones de Ana', () async {
        await SupabaseReceptionRepository(owner).checkIn(lodgingId, code);
        await expectLater(
          SupabaseBookingRepository(beto).extensionOptions(bookingId),
          _failsWith(BookingFailureReason.notFound),
        );
      });

      test('Ana paga solo la diferencia y su salida se mueve', () async {
        final before = await anaBookings.booking(bookingId);
        final options = await anaBookings.extensionOptions(bookingId);
        expect(options.map((o) => o.blockHours), [6, 12]);
        expect(options.map((o) => o.priceCents), [1500, 5000]);
        expect(options.every((o) => o.isAvailable), isTrue);
        expect(
          options.first.departure,
          before.arrival.add(const Duration(hours: 6)),
        );

        final key = newIdempotencyKey();
        final extensionId = await anaBookings.requestExtension(
          bookingId: bookingId,
          blockHours: 6,
          idempotencyKey: key,
        );
        expect(
          await anaBookings.requestExtension(
            bookingId: bookingId,
            blockHours: 6,
            idempotencyKey: key,
          ),
          extensionId,
        );
        final session = await anaBookings.startExtensionPayment(extensionId);
        expect(session.amountCents, 1500);
        await anaBookings.completeDemoPayment(
          session.paymentId,
          approved: true,
        );

        final after = await anaBookings.booking(bookingId);
        expect(after.blockHours, 6);
        expect(after.departure, before.arrival.add(const Duration(hours: 6)));
        expect(after.totalCents, 5500);
        expect(after.extensions, hasLength(1));
        expect(after.extensions.single.fromBlockHours, 4);
        expect(after.extensions.single.toBlockHours, 6);
        expect(after.extensions.single.amountCents, 1500);

        final notes = await SupabaseNotificationsRepository(ana).list();
        expect(notes.map((n) => n.kind), contains('booking_extended'));
      });

      test('la venta del hostal incluye las horas agregadas', () async {
        final earnings = await SupabaseEarningsRepository(owner)
            .earnings(lodgingId);
        expect(earnings.pendingGrossCents, 5500);
        expect(earnings.pendingBookings, 1);
      });

      test('si el cuarto ya está reservado después, no se ofrece', () async {
        final after = await anaBookings.booking(bookingId);
        // Beto reserva el mismo cuarto justo después de la nueva salida y la
        // limpieza.
        final betoBookings = SupabaseBookingRepository(beto);
        final created = await betoBookings.create(
          roomTypeId: roomTypeId,
          arrival: after.departure.add(const Duration(minutes: 45)),
          blockHours: 4,
          items: const {},
          idempotencyKey: newIdempotencyKey(),
        );
        final session = await betoBookings.startPayment(created.bookingId);
        await betoBookings.completeDemoPayment(
          session.paymentId,
          approved: true,
        );

        final options = await anaBookings.extensionOptions(bookingId);
        expect(options.single.blockHours, 12);
        expect(options.single.priceCents, 3500);
        expect(options.single.isAvailable, isFalse);
        await expectLater(
          anaBookings.requestExtension(
            bookingId: bookingId,
            blockHours: 12,
            idempotencyKey: newIdempotencyKey(),
          ),
          _failsWith(BookingFailureReason.noRoomAvailable),
        );
      });

      test('después de la salida ya no hay opciones', () async {
        await SupabaseReceptionRepository(owner).checkOut(bookingId);
        await expectLater(
          anaBookings.extensionOptions(bookingId),
          _failsWith(BookingFailureReason.invalidStatus),
        );
      });
    },
  );
}
