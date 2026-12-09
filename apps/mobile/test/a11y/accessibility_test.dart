// Pautas de accesibilidad de Android e iOS en las pantallas principales:
// botones de al menos 48 × 48 (Android) y 44 × 44 (iPhone), con nombre para
// el lector de pantalla, y texto con contraste suficiente.
import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_account.dart';
import '../support/fake_booking.dart';
import '../support/fake_business.dart';
import '../support/fake_earnings.dart';
import '../support/fake_explore.dart';
import '../support/fake_reception.dart';
import '../support/pump_app.dart';

Future<void> meetsGuidelines(WidgetTester tester) async {
  await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
  await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
  await expectLater(tester, meetsGuideline(textContrastGuideline));
}

FakeAccountServer signedIn() {
  final accounts = FakeAccountServer();
  accounts.currentUser = accounts.seed(email: 'rosa@correo.pe', password: 'x');
  return accounts;
}

void main() {
  // Pantalla → lo que debe verse en ella, para saber que se abrió.
  final cases = <String, Future<void> Function(WidgetTester)>{
    'Explorar con resultados': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()..seedLodging(),
    ),
    'Ficha del hostal': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()..seedLodging(),
      initialLocation: '/hostal/l1',
    ),
    'Bienvenida': (tester) => tester.pumpAlPaso(ageGate: FakeAgeGate()),
    'Ingresar': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      initialLocation: '/ingresar',
    ),
    'Crear cuenta': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      initialLocation: '/registro',
    ),
    'Crear contraseña nueva': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      initialLocation: '/recuperar-contrasena',
    ),
    'Cambiar contraseña': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/cambiar-contrasena',
    ),
    'Perfil sin sesión, con documentos': (tester) =>
        tester.pumpAlPaso(config: demoSiteConfig, initialLocation: '/perfil'),
    'Perfil con sesión': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/perfil',
    ),
    'Mis reservas': (tester) {
      // Una confirmada y una terminada que invita a calificar (parte 9G).
      final booking = FakeBookingServer()
        ..seed(
          status: BookingStatus.completed,
          arrival: DateTime(2026, 11, 18, 16),
          checkedOutAt: DateTime(2026, 11, 18, 20),
        )
        ..seed();
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: booking,
        initialLocation: '/reservas',
      );
    },
    'Detalle de la reserva': (tester) {
      final booking = FakeBookingServer();
      final b = booking.seed(
        status: BookingStatus.confirmed,
        receptionPhone: '+51987654321',
      );
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: booking,
        initialLocation: '/reservas/${b.id}',
      );
    },
    // Parte 9D: la hoja para agregar horas, abierta sobre la reserva.
    'Agregar horas': (tester) async {
      final booking = FakeBookingServer();
      final arrival = DateTime(2026, 11, 19, 19);
      final b = booking.seed(status: BookingStatus.checkedIn, arrival: arrival);
      booking.offeredExtensions[b.id] = [
        ExtensionOption(
          blockHours: 6,
          extraHours: 2,
          priceCents: 1200,
          departure: arrival.add(const Duration(hours: 6)),
          isAvailable: true,
        ),
        ExtensionOption(
          blockHours: 12,
          extraHours: 8,
          priceCents: 4000,
          departure: arrival.add(const Duration(hours: 12)),
          isAvailable: false,
        ),
      ];
      await tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: booking,
        initialLocation: '/reservas/${b.id}',
      );
      final button = find.byKey(const Key('booking-extend'));
      await tester.scrollUntilVisible(
        button,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(button);
      await tester.pumpAndSettle();
    },
    'Modo negocio': (tester) {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts)
        ..seed(accounts.currentUser!.id);
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio',
      );
    },
    'Reservar': (tester) {
      final booking = FakeBookingServer();
      booking.menus['l1'] = const [
        MenuItem(
          productId: 'gaseosa',
          name: 'Gaseosa',
          priceCents: 400,
          category: 'drinks',
        ),
      ];
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        explore: FakeExploreServer()..seedLodging(priceCents: 4500),
        booking: booking,
        initialLocation: '/reservar/l1/l1-suite',
      );
    },
    'Verificar celular': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/verificar-celular',
    ),
    'Ayuda': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/ayuda',
    ),
    'Registrar hostal': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/negocio/hostal/nuevo',
    ),
    'Ficha del hostal (negocio)': (tester) {
      final accounts = signedIn();
      final business = FakeBusinessServer(accounts);
      // Publicado, para revisar también la tarjeta de pausa (parte 9C).
      final lodging = business.seed(
        accounts.currentUser!.id,
        status: LodgingStatus.published,
      );
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        business: business,
        initialLocation: '/negocio/hostal/${lodging.id}',
      );
    },
    'Personal': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      initialLocation: '/negocio/hostal/l1/personal',
    ),
    'Ingresos': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      earnings: FakeEarningsServer(),
      initialLocation: '/negocio/hostal/l1/ingresos',
    ),
    'Recepción': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      server: signedIn(),
      reception: FakeReceptionServer()..seedDay(),
      initialLocation: '/negocio/hostal/l1/hoy',
    ),
    // Parte 9E: la pantalla común sin conexión y la de actualizar.
    'Sin conexión': (tester) => tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()
        ..seedLodging()
        ..nextFailure = ExploreFailureReason.network,
      probe: () async => false,
    ),
    'Actualiza Al Paso': (tester) =>
        tester.pumpAlPaso(config: demoServerConfig, appStatus: _OldVersion()),
    // Parte 9G: calificar, leer comentarios y las respuestas de Ayuda.
    'Calificar la estadía': (tester) {
      final booking = FakeBookingServer();
      final b = booking.seed(
        status: BookingStatus.completed,
        arrival: DateTime(2026, 11, 18, 16),
        checkedOutAt: DateTime(2026, 11, 18, 20),
      );
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: signedIn(),
        booking: booking,
        initialLocation: '/reservas/${b.id}',
      );
    },
    'Ficha con calificaciones': (tester) {
      final explore = FakeExploreServer()
        ..seedLodging(ratingAvg: 4.5, ratingCount: 4);
      explore.reviewsByLodging['l1'] = [
        LodgingReview(
          rating: 5,
          comment: 'Muy limpio y discreto.',
          month: DateTime(2026, 11),
        ),
      ];
      return tester.pumpAlPaso(
        config: demoServerConfig,
        explore: explore,
        initialLocation: '/hostal/l1',
      );
    },
    'Mis consultas': (tester) {
      final accounts = signedIn();
      accounts.cases.add(
        SupportCase(
          id: 'c1',
          subject: 'No encuentro la entrada',
          message: 'El hostal no tiene letrero en la puerta.',
          createdAt: DateTime(2026, 11, 17, 21),
          resolution: 'La entrada es por la puerta verde, junto a la farmacia.',
          resolvedAt: DateTime(2026, 11, 18, 9),
        ),
      );
      return tester.pumpAlPaso(
        config: demoServerConfig,
        server: accounts,
        initialLocation: '/ayuda/consultas',
      );
    },
  };

  const mustSee = {
    'Explorar con resultados': 'Hostal Sol',
    'Ficha del hostal': 'Suite',
    'Bienvenida': 'Tengo 18 años o más',
    'Ingresar': 'Iniciar sesión',
    'Crear cuenta': 'Crear cuenta',
    'Crear contraseña nueva': 'Enviar código',
    'Cambiar contraseña': 'Contraseña actual',
    'Perfil sin sesión, con documentos': 'Política de privacidad',
    'Perfil con sesión': 'Ir al modo negocio',
    'Mis reservas': 'K7X9QA',
    'Detalle de la reserva': 'K7X9QA',
    'Agregar horas': 'pagas solo la diferencia',
    'Modo negocio': 'Hostal Sol',
    'Reservar': 'Reservar',
    'Verificar celular': 'Verifica tu celular',
    'Ayuda': 'Ayuda',
    'Registrar hostal': 'Registrar hostal',
    'Ficha del hostal (negocio)': 'Av. Larco 123',
    'Personal': 'Personal',
    'Ingresos': 'Ingresos',
    'Recepción': 'Carla · K7X9QA',
    'Sin conexión': 'Volveremos a intentar solos',
    'Actualiza Al Paso': 'Instala la versión nueva',
    'Calificar la estadía': '¿Qué tal tu estadía?',
    'Ficha con calificaciones': 'Muy limpio y discreto.',
    'Mis consultas': 'Respuesta de Al Paso',
  };

  for (final entry in cases.entries) {
    testWidgets('accesible: ${entry.key}', (tester) async {
      final semantics = tester.ensureSemantics();
      await entry.value(tester);
      expect(
        find.textContaining(mustSee[entry.key]!, skipOffstage: false),
        findsWidgets,
      );
      await meetsGuidelines(tester);
      semantics.dispose();
    });
  }

  // Teléfono chico con letra al 200 %: nada se desborda.
  for (final entry in cases.entries) {
    testWidgets('letra grande: ${entry.key}', (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await entry.value(tester);
      final error = tester.takeException();
      if (error is FlutterError) debugPrint(error.toStringDeep());
      expect(error, isNull);

      // Ninguna fila deja texto a la derecha: con letra grande, el texto de
      // la izquierda queda en una columna angosta y las palabras se parten
      // (reporte local 7A-7B, Mis reservas).
      for (final tile in tester.widgetList<ListTile>(
        find.byType(ListTile, skipOffstage: false),
      )) {
        final trailing = tile.trailing;
        if (trailing == null) continue;
        expect(
          find.descendant(
            of: find.byWidget(trailing, skipOffstage: false),
            matching: find.byType(Text, skipOffstage: false),
            matchRoot: true,
          ),
          findsNothing,
          reason: 'texto a la derecha de "${_titleOf(tile)}"',
        );
      }
    });
  }
}

String _titleOf(ListTile tile) => switch (tile.title) {
  final Text t => t.data ?? '',
  _ => '${tile.title}',
};

class _OldVersion implements AppStatusRepository {
  @override
  Future<AppStatus> load() async => const AppStatus(
    currentBuild: 3,
    minBuild: 5,
    updateUrl: 'https://alpaso.example/apk',
  );
}
