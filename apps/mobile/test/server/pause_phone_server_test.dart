@Tags(['server'])
library;

import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/data/business_repository.dart';
import 'package:alpaso/features/business/domain/business_failure.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

Matcher _bookingFails(BookingFailureReason reason) =>
    throwsA(isA<BookingFailure>().having((f) => f.reason, 'reason', reason));

Matcher _businessFails(BusinessFailureReason reason) =>
    throwsA(isA<BusinessFailure>().having((f) => f.reason, 'reason', reason));

/// Parte 9C: la pausa y el teléfono de recepción los decide el servidor.
void main() {
  final run = DateTime.now().microsecondsSinceEpoch;
  final arrival = limaNow().add(const Duration(hours: 3));
  const spot = LatLng(-12.31, -76.81);

  group(
    'pausa y teléfono contra el servidor',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient owner;
      late SupabaseClient admin;
      late SupabaseClient ana;
      late SupabaseClient luis;
      late SupabaseClient visitor;
      late SupabaseBusinessRepository business;
      late SupabaseBookingRepository anaBookings;
      late SupabaseExploreRepository explore;
      late String lodgingId;
      late String roomTypeId;

      setUpAll(() async {
        SharedPreferences.setMockInitialValues({});
        admin = phone(secretKey);
        owner = await adultAccount('duena.pausa.$run@example.test');
        final ids = await publishLodging(
          owner: owner,
          admin: admin,
          name: 'Hostal Pausa $run',
          spot: spot,
        );
        lodgingId = ids.lodgingId;
        roomTypeId = ids.roomTypeId;
        business = SupabaseBusinessRepository(owner);
        ana = await adultAccount('ana.pausa.$run@example.test');
        luis = await adultAccount('luis.pausa.$run@example.test');
        anaBookings = SupabaseBookingRepository(ana);
        visitor = phone();
        explore = SupabaseExploreRepository(visitor);
      });

      tearDownAll(() async {
        for (final c in [owner, admin, ana, luis, visitor]) {
          await c.dispose();
        }
      });

      SearchQuery query() =>
          SearchQuery(arrival: arrival, center: spot, nearMe: true);

      Future<bool> found() async => (await explore.search(
        query(),
        limaNow(),
      )).any((r) => r.lodgingId == lodgingId);

      test('en pausa no aparece, no cotiza y no se reserva', () async {
        expect(await found(), isTrue);

        await business.pauseBookings(lodgingId, minutes: 60);
        final mine = await business.lodging(lodgingId);
        expect(mine.pause.isActive(limaNow()), isTrue);
        expect(
          mine.pause.pausedUntil!.difference(limaNow()).inMinutes,
          inInclusiveRange(58, 60),
        );

        expect(await found(), isFalse);
        final public = await explore.lodging(lodgingId);
        expect(public.pause.isActive(limaNow()), isTrue);
        final offer = await explore.offer(lodgingId, arrival, 4);
        expect(offer.every((t) => !t.isBookable), isTrue);

        await expectLater(
          anaBookings.quote(
            roomTypeId: roomTypeId,
            arrival: arrival,
            blockHours: 4,
            items: const {},
          ),
          _bookingFails(BookingFailureReason.lodgingPaused),
        );
        await expectLater(
          anaBookings.create(
            roomTypeId: roomTypeId,
            arrival: arrival,
            blockHours: 4,
            items: const {},
            idempotencyKey: newIdempotencyKey(),
          ),
          _bookingFails(BookingFailureReason.lodgingPaused),
        );

        await business.resumeBookings(lodgingId);
        expect(await found(), isTrue);
        final quote = await anaBookings.quote(
          roomTypeId: roomTypeId,
          arrival: arrival,
          blockHours: 4,
          items: const {},
        );
        expect(quote.totalCents, 4500);
      });

      test('una pausa sin hora dura hasta volver a abrir', () async {
        await business.pauseBookings(lodgingId);
        final mine = await business.lodging(lodgingId);
        expect(mine.pause.pausedUntil, isNull);
        expect(mine.pause.isActive(limaNow()), isTrue);
        expect(await found(), isFalse);
        await business.resumeBookings(lodgingId);
        expect(await found(), isTrue);
      });

      test('minutos fuera de rango o cuenta ajena no pausan', () async {
        await expectLater(
          business.pauseBookings(lodgingId, minutes: 5),
          _businessFails(BusinessFailureReason.invalidData),
        );
        await expectLater(
          SupabaseBusinessRepository(luis).pauseBookings(lodgingId),
          _businessFails(BusinessFailureReason.notOwner),
        );
        expect(await found(), isTrue);
      });

      test('el teléfono solo lo ve quien tiene una reserva pagada', () async {
        await expectLater(
          business.setReceptionPhone(lodgingId, '12345'),
          _businessFails(BusinessFailureReason.invalidPhone),
        );
        await expectLater(
          SupabaseBusinessRepository(luis)
              .setReceptionPhone(lodgingId, '987654321'),
          _businessFails(BusinessFailureReason.notOwner),
        );
        expect(
          await business.setReceptionPhone(lodgingId, '987 654 321'),
          '+51987654321',
        );
        expect(
          (await business.lodging(lodgingId)).receptionPhone,
          '+51987654321',
        );

        // Sin cuenta no hay permiso; con cuenta y sin reserva, no se ve.
        await expectLater(
          visitor.from('lodging_contacts').select(),
          throwsA(isA<PostgrestException>()),
        );
        expect(
          await luis
              .from('lodging_contacts')
              .select()
              .eq('lodging_id', lodgingId),
          isEmpty,
        );

        final created = await anaBookings.create(
          roomTypeId: roomTypeId,
          arrival: arrival,
          blockHours: 4,
          items: const {},
          idempotencyKey: newIdempotencyKey(),
        );
        // Sin pagar todavía no.
        expect(
          (await anaBookings.booking(created.bookingId)).receptionPhone,
          isNull,
        );

        final session = await anaBookings.startPayment(created.bookingId);
        await anaBookings.completeDemoPayment(
          session.paymentId,
          approved: true,
        );
        final paid = await anaBookings.booking(created.bookingId);
        expect(paid.status, BookingStatus.confirmed);
        expect(paid.receptionPhone, '+51987654321');
        expect(
          (await anaBookings.myBookings())
              .singleWhere((b) => b.id == created.bookingId)
              .receptionPhone,
          '+51987654321',
        );

        // Al cancelar deja de verlo.
        await anaBookings.cancel(created.bookingId);
        expect(
          (await anaBookings.booking(created.bookingId)).receptionPhone,
          isNull,
        );

        // En blanco se quita.
        expect(await business.setReceptionPhone(lodgingId, ' '), isNull);
        expect((await business.lodging(lodgingId)).receptionPhone, isNull);
      });
    },
  );
}
