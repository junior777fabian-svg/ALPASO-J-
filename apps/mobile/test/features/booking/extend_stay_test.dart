import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/booking/presentation/demo_checkout_screen.dart';
import 'package:alpaso/features/my_bookings/presentation/booking_detail_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/fake_booking.dart';
import '../../support/pump_app.dart';

/// La hora que fija `pumpAlPaso`.
final now = DateTime(2026, 11, 19, 20);

FakeAccountServer signedIn() {
  final accounts = FakeAccountServer();
  accounts.currentUser = accounts.seed(
    email: 'cli@correo.pe',
    password: 'clave-segura',
  );
  return accounts;
}

Future<void> reveal(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
}

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  await reveal(tester, finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Una estadía en curso de 4 horas: llegó a las 19:00 y sale a las 23:00.
({FakeBookingServer server, Booking booking}) inCourse() {
  final server = FakeBookingServer();
  final booking = server.seed(
    status: BookingStatus.checkedIn,
    arrival: now.subtract(const Duration(hours: 1)),
  );
  server.offeredExtensions[booking.id] = [
    ExtensionOption(
      blockHours: 6,
      extraHours: 2,
      priceCents: 1200,
      departure: booking.arrival.add(const Duration(hours: 6)),
      isAvailable: true,
    ),
    ExtensionOption(
      blockHours: 12,
      extraHours: 8,
      priceCents: 4000,
      departure: booking.arrival.add(const Duration(hours: 12)),
      isAvailable: false,
    ),
  ];
  return (server: server, booking: booking);
}

Future<void> openDetail(
  WidgetTester tester,
  FakeBookingServer server,
  Booking booking,
) => tester.pumpAlPaso(
  config: demoServerConfig,
  server: signedIn(),
  booking: server,
  initialLocation: '/reservas/${booking.id}',
);

void main() {
  testWidgets('agrega 2 horas, paga en demo y ve la nueva salida', (
    tester,
  ) async {
    final (:server, :booking) = inCourse();
    await openDetail(tester, server, booking);

    await tapFinder(tester, find.byKey(const Key('booking-extend')));
    expect(find.byKey(const Key('extend-sheet')), findsOneWidget);
    expect(find.text('+2 horas · sales a las 01:00'), findsOneWidget);
    expect(find.text('+S/ 12.00'), findsOneWidget);
    expect(find.text('Tu estadía queda en 6 h'), findsOneWidget);
    expect(
      find.text('El cuarto ya está reservado en ese horario'),
      findsOneWidget,
    );
    // Lo ocupado no se puede elegir.
    await tester.tap(find.byKey(const Key('extend-12')));
    await tester.pumpAndSettle();
    expect(server.extensionRequests, isEmpty);

    await tester.tap(find.byKey(const Key('extend-6')));
    await tester.pumpAndSettle();
    expect(server.extensionRequests, [(booking.id, 6)]);
    expect(find.byType(PaymentScreen), findsOneWidget);
    expect(find.text('Pagar horas extra'), findsOneWidget);
    expect(find.byKey(const Key('demo-gateway-label')), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const Key('payment-amount'))).data,
      'S/ 12.00',
    );

    await tapFinder(tester, find.byKey(const Key('demo-approve')));
    expect(find.byType(BookingDetailScreen), findsOneWidget);
    await reveal(tester, find.text('Horas agregadas: de 4 h a 6 h'));
    expect(find.text('S/ 12.00'), findsOneWidget);
    expect(find.textContaining('01:00'), findsWidgets);
    expect(find.text('S/ 57.00'), findsWidgets);
    expect(server.bookings[booking.id]!.blockHours, 6);
  });

  testWidgets('una reserva que aún no empieza no ofrece horas', (tester) async {
    final server = FakeBookingServer();
    final booking = server.seed();
    await openDetail(tester, server, booking);

    await reveal(tester, find.textContaining('Cómo llegar'));
    expect(find.byKey(const Key('booking-extend')), findsNothing);
  });

  testWidgets('sin conexión no ofrece horas', (tester) async {
    final server = FakeBookingServer();
    final booking = server.seed(
      status: BookingStatus.checkedIn,
      arrival: now.subtract(const Duration(hours: 1)),
      offline: true,
    );
    await openDetail(tester, server, booking);

    await reveal(tester, find.textContaining('Cómo llegar'));
    expect(find.byKey(const Key('booking-extend')), findsNothing);
  });

  testWidgets('si el cuarto no vende bloques más largos lo explica', (
    tester,
  ) async {
    final (:server, :booking) = inCourse();
    server.offeredExtensions[booking.id] = const [];
    await openDetail(tester, server, booking);

    await tapFinder(tester, find.byKey(const Key('booking-extend')));
    expect(find.byKey(const Key('extend-none')), findsOneWidget);
  });

  testWidgets('si el hostal está en pausa lo explica', (tester) async {
    final (:server, :booking) = inCourse();
    await openDetail(tester, server, booking);

    server.nextFailure = BookingFailureReason.lodgingPaused;
    await tapFinder(tester, find.byKey(const Key('booking-extend')));
    expect(
      find.text(
        'El hostal no está recibiendo reservas ahora. Consulta en recepción.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('si el horario se ocupó al pedirlo, avisa y sigue en la hoja', (
    tester,
  ) async {
    final (:server, :booking) = inCourse();
    await openDetail(tester, server, booking);

    await tapFinder(tester, find.byKey(const Key('booking-extend')));
    server.nextFailure = BookingFailureReason.noRoomAvailable;
    await tester.tap(find.byKey(const Key('extend-6')));
    await tester.pumpAndSettle();

    expect(
      find.text('Ese horario se acaba de ocupar. Elige otro.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('extend-sheet')), findsOneWidget);
    expect(find.byType(PaymentScreen), findsNothing);
  });

  testWidgets('un pago de horas que vence se explica', (tester) async {
    final (:server, :booking) = inCourse();
    await openDetail(tester, server, booking);
    await tapFinder(tester, find.byKey(const Key('booking-extend')));
    await tester.tap(find.byKey(const Key('extend-6')));
    await tester.pumpAndSettle();

    server.nextFailure = BookingFailureReason.extensionExpired;
    await tapFinder(tester, find.byKey(const Key('demo-approve')));
    expect(
      find.textContaining('Se acabó el tiempo para pagar las horas'),
      findsOneWidget,
    );
  });
}
