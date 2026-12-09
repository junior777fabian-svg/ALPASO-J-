@Tags(['server'])
library;

import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/data/business_repository.dart';
import 'package:alpaso/features/business/data/reception_repository.dart';
import 'package:alpaso/features/business/domain/offer.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/notifications/data/notifications_repository.dart';
import 'package:alpaso/features/profile/data/profile_repository.dart';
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
    'calificaciones y respuestas de Ayuda contra el servidor',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient admin;
      late SupabaseClient owner;
      late List<SupabaseClient> guests;
      late String lodgingId;
      late String roomTypeId;
      final bookingIds = <String>[];
      const spot = LatLng(-12.38, -76.88);

      /// Reserva para dentro de 5 minutos, paga, entra y sale.
      Future<String> stay(SupabaseClient guest) async {
        final bookings = SupabaseBookingRepository(guest);
        final created = await bookings.create(
          roomTypeId: roomTypeId,
          arrival: limaNow().add(const Duration(minutes: 5)),
          blockHours: 4,
          items: const {},
          idempotencyKey: newIdempotencyKey(),
        );
        final session = await bookings.startPayment(created.bookingId);
        await bookings.completeDemoPayment(session.paymentId, approved: true);
        final reception = SupabaseReceptionRepository(owner);
        await reception.checkIn(lodgingId, created.code);
        await reception.checkOut(created.bookingId);
        return created.bookingId;
      }

      setUpAll(() async {
        SharedPreferences.setMockInitialValues({});
        admin = phone(secretKey);
        owner = await adultAccount('duena.estrellas.$run@example.test');
        guests = [
          for (final name in ['ana', 'beto', 'carla'])
            await adultAccount('$name.estrellas.$run@example.test'),
        ];
        final ids = await publishLodging(
          owner: owner,
          admin: admin,
          name: 'Hostal Estrellas $run',
          spot: spot,
          roomType: const RoomTypeDraft(
            name: 'Doble',
            rates: {4: 4000},
            rooms: ['401', '402', '403'],
          ),
        );
        lodgingId = ids.lodgingId;
        roomTypeId = ids.roomTypeId;
        for (final guest in guests) {
          bookingIds.add(await stay(guest));
        }
      });

      tearDownAll(() async {
        for (final c in [admin, owner, ...guests]) {
          await c.dispose();
        }
      });

      test(
        'al salir llega la invitación y la reserva se puede calificar',
        () async {
          final notes = await SupabaseNotificationsRepository(guests[0]).list();
          final invite = notes.firstWhere((n) => n.kind == 'review_request');
          expect(invite.bookingId, bookingIds[0]);
          expect(invite.title, '¿Qué tal tu estadía?');

          final booking = await SupabaseBookingRepository(guests[0])
              .booking(bookingIds[0]);
          expect(booking.checkedOutAt, isNotNull);
          expect(booking.review, isNull);
          expect(booking.canReview(limaNow()), isTrue);
        },
      );

      test('nadie califica la estadía de otra cuenta', () async {
        await expectLater(
          SupabaseBookingRepository(guests[1])
              .submitReview(bookingId: bookingIds[0], rating: 1, comment: ''),
          _failsWith(BookingFailureReason.notFound),
        );
      });

      test('Ana califica, la cambia y la ve en su reserva', () async {
        final bookings = SupabaseBookingRepository(guests[0]);
        await expectLater(
          bookings.submitReview(
            bookingId: bookingIds[0],
            rating: 6,
            comment: '',
          ),
          _failsWith(BookingFailureReason.invalidRating),
        );
        await bookings.submitReview(
          bookingId: bookingIds[0],
          rating: 5,
          comment: 'Limpio.',
        );
        await bookings.submitReview(
          bookingId: bookingIds[0],
          rating: 4,
          comment: '  Limpio y puntual.  ',
        );
        final booking = await bookings.booking(bookingIds[0]);
        expect(booking.review?.rating, 4);
        expect(booking.review?.comment, 'Limpio y puntual.');
        expect(booking.review?.isHidden, isFalse);
        final list = await bookings.myBookings();
        expect(list.single.review?.rating, 4, reason: 'la lista también');
      });

      test('con una calificación no hay promedio ni comentarios', () async {
        final explore = SupabaseExploreRepository(phone());
        final lodging = await explore.lodging(lodgingId);
        expect(lodging.ratingCount, 1);
        expect(lodging.ratingAvg, isNull);
        expect(await explore.reviews(lodgingId), isEmpty);
      });

      test('desde 3, el público ve el promedio y los comentarios', () async {
        await SupabaseBookingRepository(guests[1])
            .submitReview(bookingId: bookingIds[1], rating: 3, comment: '');
        await SupabaseBookingRepository(guests[2]).submitReview(
          bookingId: bookingIds[2],
          rating: 5,
          comment: 'Muy buena atención.',
        );

        final explore = SupabaseExploreRepository(phone());
        final lodging = await explore.lodging(lodgingId);
        expect(lodging.ratingCount, 3);
        expect(lodging.ratingAvg, 4.0);

        final reviews = await explore.reviews(lodgingId);
        expect(
          reviews.map((r) => (r.rating, r.comment)),
          unorderedEquals([
            (4, 'Limpio y puntual.'),
            (5, 'Muy buena atención.'),
          ]),
          reason: 'sin comentario no sale',
        );
        final month = limaNow();
        expect(
          reviews.every(
            (r) => r.month.year == month.year && r.month.month == month.month,
          ),
          isTrue,
        );

        final found = await explore.search(
          SearchQuery(
            center: spot,
            arrival: limaNow().add(const Duration(hours: 2)),
            blockHours: 4,
            nearMe: true,
          ),
          limaNow(),
        );
        final result = found.firstWhere((r) => r.lodgingId == lodgingId);
        expect(result.ratingAvg, 4.0);
        expect(result.ratingCount, 3);
      });

      test('la dueña ve su promedio, no quién calificó', () async {
        final lodging = await SupabaseBusinessRepository(owner)
            .lodging(lodgingId);
        expect(lodging.ratingAvg, 4.0);
        final rows = await owner.from('reviews').select('customer_id');
        expect(rows, isEmpty);
      });

      test('una calificación oculta deja de contar', () async {
        final rows = await admin.rpc<List<dynamic>>('admin_list_reviews');
        final carla = rows.cast<Map<String, dynamic>>().firstWhere(
          (r) => r['comment'] == 'Muy buena atención.',
        );
        await admin.rpc<void>(
          'admin_hide_review',
          params: {'p_review_id': carla['id'], 'p_reason': 'Prueba'},
        );

        final explore = SupabaseExploreRepository(phone());
        final lodging = await explore.lodging(lodgingId);
        expect(lodging.ratingCount, 2);
        expect(lodging.ratingAvg, isNull);
        expect(await explore.reviews(lodgingId), isEmpty);

        final booking = await SupabaseBookingRepository(guests[2])
            .booking(bookingIds[2]);
        expect(booking.review?.isHidden, isTrue);
      });

      test('la respuesta de Ayuda llega con aviso y se lee', () async {
        final profiles = SupabaseProfileRepository(guests[0]);
        await profiles.createSupportCase(
          'No encuentro la entrada',
          'El hostal no tiene letrero en la puerta.',
        );
        var cases = await profiles.mySupportCases();
        expect(cases.single.isResolved, isFalse);

        await admin.rpc<void>(
          'admin_resolve_support_case',
          params: {
            'p_case_id': cases.single.id,
            'p_resolution': 'La entrada es por la puerta verde.',
          },
        );
        cases = await profiles.mySupportCases();
        expect(cases.single.isResolved, isTrue);
        expect(cases.single.resolution, 'La entrada es por la puerta verde.');

        final notes = await SupabaseNotificationsRepository(guests[0]).list();
        expect(
          notes.map((n) => (n.kind, n.title)),
          contains(('support_resolved', 'Respondimos tu consulta')),
        );
        expect(
          await SupabaseProfileRepository(guests[1]).mySupportCases(),
          isEmpty,
          reason: 'cada cuenta ve solo las suyas',
        );
      });
    },
  );
}
