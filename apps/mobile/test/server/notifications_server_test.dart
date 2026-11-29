@Tags(['server'])
library;

import 'package:alpaso/core/time/lima_time.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/business/data/business_repository.dart';
import 'package:alpaso/features/business/domain/offer.dart';
import 'package:alpaso/features/notifications/data/notifications_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

void main() {
  final run = DateTime.now().microsecondsSinceEpoch;

  group(
    'avisos contra el servidor (parte 8A)',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient owner;
      late SupabaseClient admin;
      late SupabaseClient carla;

      setUpAll(() async {
        admin = phone(secretKey);
        owner = await adultAccount('duena.avisos.$run@example.test');
        carla = await adultAccount('carla.avisos.$run@example.test');
      });

      tearDownAll(() async {
        for (final c in [owner, admin, carla]) {
          await c.dispose();
        }
      });

      test('pagar una reserva avisa a la cliente y al hostal', () async {
        final ids = await publishLodging(
          owner: owner,
          admin: admin,
          name: 'Hostal Avisos $run',
          spot: const LatLng(-12.31, -76.81),
        );
        final bookings = SupabaseBookingRepository(carla);
        final created = await bookings.create(
          roomTypeId: ids.roomTypeId,
          arrival: limaNow().add(const Duration(hours: 2)),
          blockHours: 4,
          items: const {},
          idempotencyKey: newIdempotencyKey(),
        );
        final payment = await bookings.startPayment(created.bookingId);
        await bookings.completeDemoPayment(payment.paymentId, approved: true);

        final carlaInbox = SupabaseNotificationsRepository(carla);
        final mine = await carlaInbox.list();
        expect(mine.first.kind, 'booking_confirmed');
        expect(mine.first.body, contains(created.code));
        expect(mine.first.bookingId, created.bookingId);
        expect(await carlaInbox.unreadCount(), 1);

        final ownerInbox = SupabaseNotificationsRepository(owner);
        final hostSide = await ownerInbox.list();
        expect(hostSide.first.kind, 'host_new_booking');
        expect(hostSide.first.lodgingId, ids.lodgingId);

        await carlaInbox.markAllRead();
        expect(await carlaInbox.unreadCount(), 0);
        expect(await ownerInbox.unreadCount(), 1, reason: 'la dueña no leyó');
      });

      test(
        'la foto de un extra se sube, se ve en la carta y se quita (8D)',
        () async {
          final ids = await publishLodging(
            owner: owner,
            admin: admin,
            name: 'Hostal Fotos $run',
            spot: const LatLng(-12.32, -76.82),
          );
          final business = SupabaseBusinessRepository(owner);
          await business.saveProduct(
            ids.lodgingId,
            const ProductDraft(
              name: 'Gaseosa',
              category: ProductCategory.drinks,
              priceCents: 400,
            ),
          );
          var product = (await business.products(ids.lodgingId)).single;
          expect(product.photo, isNull);

          await business.setProductPhoto(ids.lodgingId, product, testPng);
          product = (await business.products(ids.lodgingId)).single;
          expect(product.photo!.storagePath, startsWith('${ids.lodgingId}/'));

          // El cliente la ve en la carta, y el archivo es público.
          final menu = await SupabaseBookingRepository(carla)
              .menu(ids.lodgingId);
          final url = menu.single.photoUrl!;
          expect((await http.get(Uri.parse(url))).statusCode, 200);

          await business.removeProductPhoto(product);
          expect((await business.products(ids.lodgingId)).single.photo, isNull);
          expect(
            (await http.get(Uri.parse(url))).statusCode,
            isNot(200),
            reason: 'el archivo también se borró',
          );
        },
      );
    },
  );
}
