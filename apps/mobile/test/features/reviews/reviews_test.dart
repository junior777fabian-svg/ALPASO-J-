import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';
import 'package:alpaso/features/profile/presentation/support_cases_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/fake_booking.dart';
import '../../support/fake_explore.dart';
import '../../support/fake_notifications.dart';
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

Future<void> tapFinder(WidgetTester tester, Finder finder) async {
  if (finder.evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      finder,
      300,
      scrollable: find.byType(Scrollable).hitTestable().first,
    );
  }
  await Scrollable.ensureVisible(tester.element(finder), alignment: 0.5);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Una estadía que terminó ayer a las 20:00.
({FakeBookingServer server, Booking booking}) finishedStay({
  Duration ago = const Duration(days: 1),
  BookingReview? review,
}) {
  final server = FakeBookingServer();
  final booking = server.seed(
    status: BookingStatus.completed,
    arrival: now.subtract(ago).subtract(const Duration(hours: 4)),
    paidAt: now.subtract(ago).subtract(const Duration(hours: 5)),
    checkedOutAt: now.subtract(ago),
    review: review,
  );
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

Finder card(String key) => find.byKey(Key(key), skipOffstage: false);

/// Lo que anuncia el lector de pantalla, sin encenderlo en la prueba.
Finder announced(String label) => find.byWidgetPredicate(
  (w) => w is Semantics && w.properties.label == label,
);

void main() {
  group('calificar la estadía', () {
    testWidgets('elige estrellas, comenta y envía', (tester) async {
      final (:server, :booking) = finishedStay();
      await openDetail(tester, server, booking);

      expect(card('review-card'), findsOneWidget);
      expect(find.text('¿Qué tal tu estadía?'), findsOneWidget);
      expect(find.textContaining('Tienes hasta el 2 dic'), findsOneWidget);

      // Sin estrellas no se envía.
      await tapFinder(tester, find.byKey(const Key('review-star-4')));
      expect(find.text('Buena'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('review-comment')),
        '  Limpio y puntual.  ',
      );
      await tapFinder(tester, find.byKey(const Key('review-submit')));

      expect(server.reviews, [(booking.id, 4, 'Limpio y puntual.')]);
      expect(
        find.text('Gracias. Tu calificación ayuda a otros clientes.'),
        findsOneWidget,
      );
      expect(card('review-done'), findsOneWidget);
      expect(find.text('Limpio y puntual.'), findsOneWidget);
      expect(find.text('Se publica sin tu nombre.'), findsOneWidget);
    });

    testWidgets('el botón espera las estrellas', (tester) async {
      final (:server, :booking) = finishedStay();
      await openDetail(tester, server, booking);
      final submit = find.byKey(const Key('review-submit'));
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(tester.widget<FilledButton>(submit).onPressed, isNull);
      expect(find.byTooltip('5 estrellas'), findsOneWidget);
    });

    testWidgets('dentro del plazo la cambia', (tester) async {
      final (:server, :booking) = finishedStay(
        review: const BookingReview(rating: 3, comment: 'Regular.'),
      );
      await openDetail(tester, server, booking);

      expect(card('review-done'), findsOneWidget);
      expect(announced('3 estrellas'), findsOneWidget);
      await tapFinder(tester, find.byKey(const Key('review-edit')));
      expect(find.text('Regular'), findsOneWidget, reason: '3 = Regular');

      await tapFinder(tester, find.byKey(const Key('review-star-5')));
      await tapFinder(tester, find.byKey(const Key('review-submit')));
      expect(server.reviews, [(booking.id, 5, 'Regular.')]);
    });

    testWidgets('pasados 14 días no se ofrece', (tester) async {
      final (:server, :booking) = finishedStay(ago: const Duration(days: 15));
      await openDetail(tester, server, booking);
      expect(card('review-card'), findsNothing);
      expect(card('review-done'), findsNothing);
    });

    testWidgets('pasados 14 días se ve la suya, sin cambiarla', (tester) async {
      final (:server, :booking) = finishedStay(
        ago: const Duration(days: 15),
        review: const BookingReview(rating: 5),
      );
      await openDetail(tester, server, booking);
      expect(card('review-done'), findsOneWidget);
      expect(card('review-edit'), findsNothing);
    });

    testWidgets('si el equipo la ocultó, lo dice', (tester) async {
      final (:server, :booking) = finishedStay(
        review: const BookingReview(
          rating: 1,
          comment: 'Un nombre propio',
          isHidden: true,
        ),
      );
      await openDetail(tester, server, booking);
      expect(
        find.text('No se publica: el equipo de Al Paso la ocultó.'),
        findsOneWidget,
      );
    });

    testWidgets('si el servidor la rechaza, explica por qué', (tester) async {
      final (:server, :booking) = finishedStay();
      await openDetail(tester, server, booking);
      await tapFinder(tester, find.byKey(const Key('review-star-2')));
      server.nextFailure = BookingFailureReason.reviewWindowClosed;
      await tapFinder(tester, find.byKey(const Key('review-submit')));
      expect(
        find.text(
          'Ya pasaron 14 días desde tu salida: esta estadía no se puede '
          'calificar.',
        ),
        findsOneWidget,
      );
      expect(card('review-card'), findsOneWidget);
    });

    testWidgets('Mis reservas invita a calificar hasta hacerlo', (
      tester,
    ) async {
      final (:server, :booking) = finishedStay();
      server.seed(); // una confirmada no invita
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: server,
        initialLocation: '/reservas',
      );
      expect(card('booking-review-pending-${booking.id}'), findsOneWidget);
      expect(find.text('Califica tu estadía'), findsOneWidget);

      await tapFinder(tester, find.byKey(Key('booking-${booking.id}')));
      await tapFinder(tester, find.byKey(const Key('review-star-5')));
      await tapFinder(tester, find.byKey(const Key('review-submit')));
      await tester.tap(find.byTooltip('Atrás'));
      await tester.pumpAndSettle();
      expect(card('booking-review-pending-${booking.id}'), findsNothing);
    });
  });

  group('promedio y comentarios', () {
    testWidgets('la tarjeta del hostal muestra el promedio', (tester) async {
      await tester.pumpAlPaso(
        config: demoServerConfig,
        explore: FakeExploreServer()
          ..seedLodging(ratingAvg: 4.6, ratingCount: 12),
      );
      await tester.tap(find.byKey(const Key('pin-l1')));
      await tester.pumpAndSettle();
      expect(announced('4.6 de 5 estrellas, 12 calificaciones'), findsWidgets);
    });

    testWidgets('la ficha muestra lo que dicen, sin autor', (tester) async {
      final explore = FakeExploreServer()
        ..seedLodging(ratingAvg: 4.3, ratingCount: 3);
      explore.reviewsByLodging['l1'] = [
        LodgingReview(
          rating: 5,
          comment: 'Muy limpio y discreto.',
          month: DateTime(2026, 11),
        ),
        LodgingReview(
          rating: 4,
          comment: 'Buena ubicación.',
          month: DateTime(2026, 10),
        ),
      ];
      await tester.pumpAlPaso(
        config: demoServerConfig,
        explore: explore,
        initialLocation: '/hostal/l1',
      );
      expect(announced('4.3 de 5 estrellas, 3 calificaciones'), findsWidgets);
      await tapFinder(tester, find.byKey(const Key('lodging-review-1')));
      expect(find.text('Muy limpio y discreto.'), findsOneWidget);
      expect(find.text('Buena ubicación.'), findsOneWidget);
      expect(find.text('octubre 2026'), findsOneWidget);
    });

    testWidgets('sin promedio no hay sección', (tester) async {
      await tester.pumpAlPaso(
        config: demoServerConfig,
        explore: FakeExploreServer()..seedLodging(ratingCount: 2),
        initialLocation: '/hostal/l1',
      );
      await tester.pumpAndSettle();
      expect(card('lodging-reviews'), findsNothing);
      expect(find.textContaining('de 5 estrellas'), findsNothing);
    });
  });

  group('respuestas de Ayuda', () {
    testWidgets('Mis consultas muestra la respuesta', (tester) async {
      final accounts = signedIn();
      accounts.cases.addAll([
        SupportCase(
          id: 'c1',
          subject: 'No encuentro la entrada',
          message: 'El hostal no tiene letrero.',
          createdAt: DateTime(2026, 11, 17, 21),
          resolution: 'La entrada es por la puerta verde.',
          resolvedAt: DateTime(2026, 11, 18, 9),
        ),
        SupportCase(
          id: 'c2',
          subject: 'Cobro doble',
          message: 'Me cobraron dos veces la reserva.',
          createdAt: DateTime(2026, 11, 19, 10),
        ),
      ]);
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        initialLocation: '/ayuda',
      );
      await tapFinder(tester, find.byKey(const Key('support-my-cases')));

      expect(find.byType(SupportCasesScreen), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Respondida'), findsOneWidget);
      expect(find.text('Enviada el 17 nov'), findsOneWidget);
      expect(card('support-answer-c1'), findsOneWidget);
      expect(card('support-answer-c2'), findsNothing);
      expect(find.text('La entrada es por la puerta verde.'), findsOneWidget);
    });

    testWidgets('lo recién enviado aparece pendiente', (tester) async {
      final accounts = signedIn();
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        initialLocation: '/ayuda/consultas',
      );
      expect(find.text('Aún no nos has escrito.'), findsOneWidget);

      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        initialLocation: '/ayuda',
      );
      await tester.enterText(
        find.byKey(const Key('support-subject')),
        'Factura',
      );
      await tester.enterText(
        find.byKey(const Key('support-message')),
        'Necesito una factura de mi estadía.',
      );
      await tapFinder(tester, find.byKey(const Key('auth-submit')));

      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        initialLocation: '/ayuda/consultas',
      );
      expect(find.text('Factura'), findsOneWidget);
      expect(find.text('Pendiente'), findsOneWidget);
    });

    testWidgets('el aviso de respuesta lleva a Mis consultas', (tester) async {
      final notifications = FakeNotificationsServer()
        ..seed(
          kind: 'support_resolved',
          title: 'Respondimos tu consulta',
          body: 'Factura. Lee la respuesta en Ayuda, en "Mis consultas".',
          bookingId: null,
          lodgingId: null,
        );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        notifications: notifications,
        initialLocation: '/avisos',
      );
      await tester.tap(find.text('Respondimos tu consulta'));
      await tester.pumpAndSettle();
      expect(find.byType(SupportCasesScreen), findsOneWidget);
    });

    testWidgets('el aviso para calificar lleva a la reserva', (tester) async {
      final (:server, :booking) = finishedStay();
      final notifications = FakeNotificationsServer()
        ..seed(
          kind: 'review_request',
          title: '¿Qué tal tu estadía?',
          body: 'Hostal Sol: califícala de 1 a 5 desde tu reserva.',
          bookingId: booking.id,
        );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: server,
        notifications: notifications,
        initialLocation: '/avisos',
      );
      await tester.tap(find.text('¿Qué tal tu estadía?'));
      await tester.pumpAndSettle();
      expect(card('review-card'), findsOneWidget);
    });
  });
}
