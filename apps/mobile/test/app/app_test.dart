import 'package:alpaso/features/business/presentation/business_home_screen.dart';
import 'package:alpaso/features/explore/presentation/explore_screen.dart';
import 'package:alpaso/features/my_bookings/presentation/my_bookings_screen.dart';
import 'package:alpaso/features/profile/presentation/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:material_ui/material_ui.dart';

import '../support/pump_app.dart';

Finder tab(String label) => find.widgetWithText(NavigationDestination, label);

void main() {
  testWidgets('en demo no hay franja encima de las pantallas', (tester) async {
    // El dueño pidió quitarla. Lo simulado se rotula donde ocurre: la
    // pasarela de pago y el código del celular (pruebas de reserva y de
    // celular), y el perfil dice el entorno.
    await tester.pumpAlPaso(config: demoConfig);
    expect(find.text('DEMO'), findsNothing);
  });

  group('navegación del modo cliente', () {
    testWidgets('abre en Explorar con las tres pestañas', (tester) async {
      await tester.pumpAlPaso();

      expect(find.byType(ExploreScreen), findsOneWidget);
      expect(tab('Explorar'), findsOneWidget);
      expect(tab('Reservas'), findsOneWidget);
      expect(tab('Perfil'), findsOneWidget);
    });

    testWidgets('cada pestaña lleva a su pantalla', (tester) async {
      await tester.pumpAlPaso();

      await tester.tap(tab('Reservas'));
      await tester.pumpAndSettle();
      expect(find.byType(MyBookingsScreen), findsOneWidget);
      expect(find.text('Aún no tienes reservas'), findsOneWidget);

      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();
      expect(find.byType(ProfileScreen), findsOneWidget);

      await tester.tap(tab('Explorar'));
      await tester.pumpAndSettle();
      expect(find.text('Aquí verás los hostales cercanos'), findsOneWidget);
    });
  });

  group('modo negocio', () {
    testWidgets('se entra desde Perfil y se vuelve al modo cliente', (
      tester,
    ) async {
      await tester.pumpAlPaso();

      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ir al modo negocio'));
      await tester.pumpAndSettle();

      expect(find.byType(BusinessHomeScreen), findsOneWidget);
      // El modo negocio no comparte la barra de pestañas del cliente.
      expect(find.byType(NavigationBar), findsNothing);

      await tester.tap(find.text('Volver al modo cliente'));
      await tester.pumpAndSettle();
      expect(find.byType(ExploreScreen), findsOneWidget);
      expect(find.byType(NavigationBar), findsOneWidget);
    });
  });

  group('perfil', () {
    // Pedido del dueño (9 de diciembre de 2026): ninguna versión dice en qué
    // entorno corre ni muestra la palabra "demo".
    testWidgets('no dice en qué entorno corre la app', (tester) async {
      await tester.pumpAlPaso(config: demoConfig);
      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Entorno'), findsNothing);
      expect(
        find.textContaining(RegExp(r'\bdemo\b', caseSensitive: false)),
        findsNothing,
      );
    });

    for (final (name, config) in [
      ('demo', demoConfig),
      ('tiendas', prodConfig),
    ]) {
      testWidgets('dice la versión instalada ($name)', (tester) async {
        PackageInfo.setMockInitialValues(
          appName: 'Al Paso',
          packageName: 'pe.alpaso.app',
          version: '0.1.0',
          buildNumber: '154',
          buildSignature: '',
        );
        addTearDown(
          () => PackageInfo.setMockInitialValues(
            appName: '',
            packageName: '',
            version: '',
            buildNumber: '',
            buildSignature: '',
          ),
        );

        await tester.pumpAlPaso(config: config);
        await tester.tap(tab('Perfil'));
        await tester.pumpAndSettle();

        expect(find.text('Versión 0.1.0 (154)'), findsOneWidget);
      });
    }

    testWidgets('en producción no muestra datos de diagnóstico', (
      tester,
    ) async {
      await tester.pumpAlPaso(config: prodConfig);
      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.textContaining('Entorno'), findsNothing);
      expect(find.textContaining('ervidor'), findsNothing);
    });
  });

  group('pantallas pequeñas y letra grande', () {
    testWidgets('no se desborda en un teléfono chico con letra al 200 %', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);

      await tester.pumpAlPaso();
      for (final label in ['Reservas', 'Perfil', 'Explorar']) {
        await tester.tap(tab(label));
        await tester.pumpAndSettle();
      }

      // Un desborde habría quedado registrado como excepción de Flutter.
      expect(tester.takeException(), isNull);
    });
  });
}
