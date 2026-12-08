import 'dart:async';

import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/features/business/presentation/reception_screen.dart';
import 'package:alpaso/features/my_bookings/presentation/booking_detail_screen.dart';
import 'package:alpaso/features/notifications/presentation/notifications_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/fake_booking.dart';
import '../../support/fake_explore.dart';
import '../../support/fake_notifications.dart';
import '../../support/fake_reception.dart';
import '../../support/pump_app.dart';

FakeAccountServer signedIn() {
  final accounts = FakeAccountServer();
  accounts.currentUser = accounts.seed(email: 'ana@correo.pe', password: 'x');
  return accounts;
}

void main() {
  testWidgets('al pagar, la campana muestra el aviso nuevo sin esperar', (
    tester,
  ) async {
    final notifications = FakeNotificationsServer();
    final booking = FakeBookingServer()..onPaid = () => notifications.seed();
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      explore: FakeExploreServer()..seedLodging(),
      booking: booking,
      notifications: notifications,
      initialLocation: AppRoutes.bookings,
    );
    expect(find.byKey(const Key('notifications-bell')), findsOneWidget);
    expect(find.byTooltip('1 aviso sin leer'), findsNothing);

    unawaited(
      GoRouter.of(tester.element(find.byType(Scaffold).first))
          .push(AppRoutes.book('l1', 'l1-suite')),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('auth-submit')));
    await tester.tap(find.byKey(const Key('auth-submit')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('demo-approve')));
    await tester.tap(find.byKey(const Key('demo-approve')));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDetailScreen), findsOneWidget);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Reservas'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('1 aviso sin leer'), findsOneWidget);
  });

  testWidgets('sin sesión no hay campana', (tester) async {
    await tester.pumpAlPaso(config: demoServerConfig);
    expect(find.byKey(const Key('notifications-bell')), findsNothing);
  });

  testWidgets('la campana cuenta los avisos sin leer', (tester) async {
    final notifications = FakeNotificationsServer()
      ..seed()
      ..seed(kind: 'refund', title: 'Te devolvimos S/ 45.00')
      ..seed(read: true);
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      notifications: notifications,
    );
    expect(find.byTooltip('2 avisos sin leer'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('al abrir los avisos quedan leídos y la campana vuelve a cero', (
    tester,
  ) async {
    final notifications = FakeNotificationsServer()
      ..seed()
      ..seed(kind: 'refund', title: 'Te devolvimos S/ 45.00');
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      notifications: notifications,
    );
    await tester.tap(find.byKey(const Key('notifications-bell')));
    await tester.pumpAndSettle();

    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('Te devolvimos S/ 45.00'), findsOneWidget);
    expect(find.text('Reserva confirmada'), findsOneWidget);
    expect(find.textContaining('Hoy 19:30'), findsWidgets);
    expect(notifications.markedRead, 1);

    await tester.tap(find.byTooltip('Atrás'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Avisos'), findsOneWidget);
  });

  testWidgets('un aviso de reserva lleva a la reserva', (tester) async {
    final booking = FakeBookingServer();
    final b = booking.seed();
    final notifications = FakeNotificationsServer()..seed(bookingId: b.id);
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      booking: booking,
      notifications: notifications,
      initialLocation: '/avisos',
    );
    await tester.tap(find.text('Reserva confirmada'));
    await tester.pumpAndSettle();
    expect(find.byType(BookingDetailScreen), findsOneWidget);
  });

  testWidgets('un aviso para el hostal lleva a recepción', (tester) async {
    final notifications = FakeNotificationsServer()
      ..seed(kind: 'host_new_booking', title: 'Nueva reserva');
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      reception: FakeReceptionServer()..seedDay(),
      notifications: notifications,
      initialLocation: '/avisos',
    );
    await tester.tap(find.text('Nueva reserva'));
    await tester.pumpAndSettle();
    expect(find.byType(ReceptionScreen), findsOneWidget);
  });

  testWidgets('sin avisos lo dice', (tester) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/avisos',
    );
    expect(find.text('Aún no tienes avisos'), findsOneWidget);
  });

  testWidgets('la campana también está en el modo negocio', (tester) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      notifications: FakeNotificationsServer()..seed(),
      initialLocation: '/negocio',
    );
    expect(find.byKey(const Key('notifications-bell')), findsOneWidget);
  });
}
