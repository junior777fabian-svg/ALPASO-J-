import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/domain/booking_pause.dart';
import 'package:alpaso/features/business/domain/business_failure.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/fake_booking.dart';
import '../../support/fake_business.dart';
import '../../support/fake_explore.dart';
import '../../support/fake_reception.dart';
import '../../support/pump_app.dart';

/// La hora que fija `pumpAlPaso`.
final now = DateTime(2026, 11, 19, 20);

FakeAccountServer signedIn() {
  final accounts = FakeAccountServer();
  accounts.currentUser = accounts.seed(
    email: 'ana@correo.pe',
    password: 'clave-segura',
    fullName: 'Ana',
    adult: true,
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

String pauseTitle(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('booking-pause-title'))).data!;

void main() {
  group('reglas del teléfono, iguales al servidor', () {
    test('acepta celulares y fijos de Lima en varias formas', () {
      expect(normalizeReceptionPhone('987 654 321'), '+51987654321');
      expect(normalizeReceptionPhone('+51 987-654-321'), '+51987654321');
      expect(normalizeReceptionPhone('51987654321'), '+51987654321');
      expect(normalizeReceptionPhone('(01) 234 5678'), '+5112345678');
      expect(normalizeReceptionPhone('2345678'), isNull);
      expect(normalizeReceptionPhone('12345678'), '+5112345678');
      expect(normalizeReceptionPhone('+51 1 234 5678'), '+5112345678');
    });

    test('rechaza lo que no es un teléfono peruano', () {
      expect(normalizeReceptionPhone('87654321'), isNull);
      expect(normalizeReceptionPhone('98765432'), isNull);
      expect(normalizeReceptionPhone('+1 415 555 0100'), isNull);
      expect(normalizeReceptionPhone('hola'), isNull);
    });

    test('se muestra como se escribe en Perú', () {
      expect(displayPhone('+51987654321'), '987 654 321');
      expect(displayPhone('+5112345678'), '(01) 234 5678');
      expect(isMobilePhone('+51987654321'), isTrue);
      expect(isMobilePhone('+5112345678'), isFalse);
    });

    test('lee el teléfono como objeto o como lista', () {
      expect(
        receptionPhoneFrom({'reception_phone': '+51987654321'}),
        '+51987654321',
      );
      expect(
        receptionPhoneFrom([
          {'reception_phone': '+51987654321'},
        ]),
        '+51987654321',
      );
      expect(receptionPhoneFrom(null), isNull);
      expect(receptionPhoneFrom(const <Object>[]), isNull);
    });

    test('una pausa con hora que ya pasó no cuenta', () {
      final pause = BookingPause(
        pausedAt: now.subtract(const Duration(hours: 2)),
        pausedUntil: now.subtract(const Duration(minutes: 1)),
      );
      expect(pause.isActive(now), isFalse);
      expect(BookingPause(pausedAt: now).isActive(now), isTrue);
      expect(BookingPause.open.isActive(now), isFalse);
    });
  });

  group('pausar reservas', () {
    testWidgets('el dueño pausa una hora desde la ficha y vuelve a abrir', (
      tester,
    ) async {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(
        accounts.currentUser!.id,
        status: LodgingStatus.published,
      );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );

      await reveal(tester, find.byKey(const Key('booking-pause-card')));
      expect(pauseTitle(tester), 'Recibiendo reservas');
      await tapFinder(tester, find.byKey(const Key('booking-pause')));
      expect(find.text('¿Por cuánto tiempo?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('pause-60')));
      await tester.pumpAndSettle();

      expect(business.pauseRequests, [(lodging.id, 60)]);
      final until = now.add(const Duration(hours: 1));
      expect(
        pauseTitle(tester),
        'Reservas en pausa hasta las ${DateFormat.Hm().format(until)}',
      );
      expect(find.textContaining('nadie puede reservar'), findsOneWidget);

      await tapFinder(tester, find.byKey(const Key('booking-resume')));
      expect(pauseTitle(tester), 'Recibiendo reservas');
      expect(business.lodgings[lodging.id]!.pause.isActive(now), isFalse);
    });

    testWidgets('con letra grande la hoja de pausa no se desborda', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(
        accounts.currentUser!.id,
        status: LodgingStatus.published,
      );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );

      await tapFinder(tester, find.byKey(const Key('booking-pause')));
      expect(tester.takeException(), isNull);
      await tester.scrollUntilVisible(
        find.byKey(const Key('pause-open-ended')),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(find.byKey(const Key('pause-open-ended')));
      await tester.pumpAndSettle();
      expect(business.pauseRequests, [(lodging.id, null)]);
    });

    testWidgets('un hostal sin publicar no muestra la pausa', (tester) async {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(accounts.currentUser!.id);
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );

      expect(find.byKey(const Key('booking-pause-card')), findsNothing);
    });

    testWidgets('en Recepción se pausa hasta volver a abrir', (tester) async {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(
        accounts.currentUser!.id,
        status: LodgingStatus.published,
      );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        reception: FakeReceptionServer()..seedDay(),
        initialLocation: '/negocio/hostal/${lodging.id}/hoy',
      );

      await tapFinder(tester, find.byKey(const Key('booking-pause')));
      await tester.tap(find.byKey(const Key('pause-open-ended')));
      await tester.pumpAndSettle();

      expect(business.pauseRequests, [(lodging.id, null)]);
      expect(pauseTitle(tester), 'Reservas en pausa');
      expect(find.byKey(const Key('booking-resume')), findsOneWidget);
    });

    testWidgets('si el servidor falla lo explica y no cambia', (tester) async {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(
        accounts.currentUser!.id,
        status: LodgingStatus.published,
      );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );

      await tapFinder(tester, find.byKey(const Key('booking-pause')));
      business.nextFailure = BusinessFailureReason.network;
      await tester.tap(find.byKey(const Key('pause-180')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(pauseTitle(tester), 'Recibiendo reservas');
    });
  });

  group('teléfono de recepción', () {
    Future<FakeBusinessServer> openForm(WidgetTester tester) async {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      final lodging = business.seed(accounts.currentUser!.id);
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );
      await tester.tap(find.byTooltip('Editar datos'));
      await tester.pumpAndSettle();
      return business;
    }

    Future<void> save(WidgetTester tester) async {
      final button = find.byKey(const Key('auth-submit'));
      await tester.scrollUntilVisible(
        button,
        300,
        scrollable: find
            .descendant(
              of: find.byKey(const Key('lodging-form')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
    }

    testWidgets('el dueño lo guarda y lo ve en la ficha', (tester) async {
      final business = await openForm(tester);
      final id = business.lodgings.keys.single;
      await reveal(tester, find.byKey(const Key('lodging-phone')));
      await tester.enterText(
        find.byKey(const Key('lodging-phone')),
        '987 654 321',
      );
      await save(tester);

      expect(business.phoneRequests, [(id, '987 654 321')]);
      expect(business.lodgings[id]!.receptionPhone, '+51987654321');
      await reveal(tester, find.byKey(const Key('lodging-reception-phone')));
      expect(find.text('987 654 321'), findsOneWidget);
    });

    testWidgets('un número que no es peruano no se envía', (tester) async {
      final business = await openForm(tester);
      await reveal(tester, find.byKey(const Key('lodging-phone')));
      await tester.enterText(find.byKey(const Key('lodging-phone')), '12345');
      await save(tester);

      expect(
        find.text('Escribe un celular de 9 dígitos o un fijo de Lima.'),
        findsOneWidget,
      );
      expect(business.phoneRequests, isEmpty);
    });

    testWidgets('si no cambió no se vuelve a enviar', (tester) async {
      final business = await openForm(tester);
      await save(tester);
      expect(business.phoneRequests, isEmpty);
    });
  });

  group('el cliente', () {
    testWidgets('con la reserva pagada puede llamar o escribir', (
      tester,
    ) async {
      final links = <Uri>[];
      final server = FakeBookingServer();
      final b = server.seed(receptionPhone: '+51987654321');
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: server,
        openedLinks: links,
        initialLocation: '/reservas/${b.id}',
      );

      await tapFinder(tester, find.text('Llamar a recepción'));
      expect(links.last, Uri(scheme: 'tel', path: '+51987654321'));
      expect(find.textContaining('987 654 321'), findsOneWidget);
      await tapFinder(
        tester,
        find.byKey(const Key('booking-whatsapp-reception')),
      );
      expect(links.last, Uri.parse('https://wa.me/51987654321'));
    });

    testWidgets('un fijo no ofrece WhatsApp', (tester) async {
      final server = FakeBookingServer();
      final b = server.seed(receptionPhone: '+5112345678');
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: server,
        initialLocation: '/reservas/${b.id}',
      );

      await reveal(tester, find.byKey(const Key('booking-call-reception')));
      expect(find.textContaining('(01) 234 5678'), findsOneWidget);
      expect(find.byKey(const Key('booking-whatsapp-reception')), findsNothing);
    });

    testWidgets('sin pagar no ve el teléfono', (tester) async {
      final server = FakeBookingServer();
      final b = server.seed(
        status: BookingStatus.pendingPayment,
        receptionPhone: '+51987654321',
      );
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: server,
        initialLocation: '/reservas/${b.id}',
      );

      await reveal(tester, find.textContaining('Cómo llegar'));
      expect(find.byKey(const Key('booking-call-reception')), findsNothing);
    });

    testWidgets('la ficha de un hostal en pausa lo avisa', (tester) async {
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        explore: FakeExploreServer()
          ..seedLodging(pause: BookingPause(pausedAt: now, pausedUntil: null)),
        initialLocation: '/hostal/l1',
      );

      expect(find.byKey(const Key('lodging-paused-banner')), findsOneWidget);
      expect(
        find.text(
          'Este hostal no recibe reservas por ahora. '
          'Vuelve a mirar más tarde.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('una pausa vencida no muestra el aviso', (tester) async {
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        explore: FakeExploreServer()
          ..seedLodging(
            pause: BookingPause(
              pausedAt: now.subtract(const Duration(hours: 3)),
              pausedUntil: now.subtract(const Duration(hours: 1)),
            ),
          ),
        initialLocation: '/hostal/l1',
      );

      expect(find.byKey(const Key('lodging-paused-banner')), findsNothing);
    });

    testWidgets('al reservar en un hostal en pausa lo explica', (tester) async {
      final server = FakeBookingServer()
        ..nextFailure = BookingFailureReason.lodgingPaused;
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        explore: FakeExploreServer()..seedLodging(),
        booking: server,
        initialLocation: '/reservar/l1/l1-suite',
      );

      await tapFinder(tester, find.byKey(const Key('auth-submit')));
      expect(
        find.textContaining('no está recibiendo reservas en este momento'),
        findsOneWidget,
      );
    });
  });
}
