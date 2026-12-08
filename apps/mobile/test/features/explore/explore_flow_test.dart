import 'package:alpaso/design/widgets/dark_map.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:alpaso/features/explore/data/location_service.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/features/lodging/presentation/public_lodging_screen.dart';
import 'package:alpaso/features/lodging/presentation/public_room_type_screen.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_explore.dart';
import '../../support/pump_app.dart';

Future<FakeExploreServer> openExplore(
  WidgetTester tester, {
  FakeExploreServer? explore,
  FakeLocationService? location,
}) async {
  final server = explore ?? (FakeExploreServer()..seedLodging());
  await tester.pumpAlPaso(
    config: demoServerConfig,
    explore: server,
    location: location,
  );
  return server;
}

void main() {
  testWidgets('sin servidor, Explorar lo explica', (tester) async {
    await tester.pumpAlPaso();
    expect(find.text('Aquí verás los hostales cercanos'), findsOneWidget);
    expect(find.textContaining('no está conectada a un servidor'), findsOne);
  });

  testWidgets('sin cuenta, busca y muestra el hostal con su precio', (
    tester,
  ) async {
    final server = await openExplore(tester);

    expect(find.text('Hostal Sol'), findsOneWidget);
    expect(
      find.text('Miraflores'),
      findsOneWidget,
      reason: 'sin su ubicación, una distancia desde el centro de Lima engaña',
    );
    expect(find.text('Desde S/ 30.00 · 4 h'), findsOneWidget);
    expect(server.lastQuery!.blockHours, 4);
    expect(server.lastQuery!.arrival, isNull, reason: 'llegada: ahora');
    expect(find.text('Llegada: Ahora'), findsOneWidget);
  });

  testWidgets('cambiar la duración vuelve a buscar', (tester) async {
    final server = await openExplore(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '12 h'));
    await tester.pumpAndSettle();

    expect(server.lastQuery!.blockHours, 12);
    expect(find.text('Desde S/ 30.00 · 12 h'), findsOneWidget);
  });

  testWidgets('sin resultados lo dice', (tester) async {
    await openExplore(tester, explore: FakeExploreServer());
    expect(find.text('No hay cuartos libres'), findsOneWidget);
  });

  testWidgets('deslizar hacia abajo busca de nuevo aunque no haya resultados', (
    tester,
  ) async {
    final server = await openExplore(tester, explore: FakeExploreServer());
    // Deslizar para buscar de nuevo es de la vista de lista.
    await tester.tap(find.byTooltip('Ver lista'));
    await tester.pumpAndSettle();
    expect(find.text('No hay cuartos libres'), findsOneWidget);

    // Mientras tanto se publica un hostal (reporte local de la etapa 3).
    server.seedLodging();
    await tester.fling(
      find.text('No hay cuartos libres'),
      const Offset(0, 400),
      1000,
    );
    await tester.pumpAndSettle();

    expect(find.text('Hostal Sol'), findsOneWidget);
    expect(server.queries, hasLength(2));
  });

  testWidgets('volver a la pestaña Explorar busca de nuevo', (tester) async {
    final server = await openExplore(tester, explore: FakeExploreServer());
    server.seedLodging();

    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(NavigationDestination, 'Explorar'));
    await tester.pumpAndSettle();

    expect(find.text('Hostal Sol'), findsOneWidget);
  });

  testWidgets('al volver del modo negocio busca de nuevo y no deja avisos', (
    tester,
  ) async {
    final server = await openExplore(
      tester,
      explore: FakeExploreServer(),
      location: FakeLocationService(null, LocationProblem.deniedForever),
    );
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();
    expect(find.textContaining('está bloqueado'), findsOne);

    await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ir al modo negocio'));
    await tester.pumpAndSettle();
    // Reporte local R1: el aviso de Explorar seguía en el modo negocio.
    expect(find.textContaining('está bloqueado'), findsNothing);

    server.seedLodging();
    await tester.tap(find.text('Volver al modo cliente'));
    await tester.pumpAndSettle();
    expect(find.text('Hostal Sol'), findsOneWidget);
  });

  testWidgets(
    'con letra grande, "Llegada" y "Filtros" van uno debajo del otro',
    (tester) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await openExplore(tester);

      final arrival = tester.getRect(find.byKey(const Key('explore-arrival')));
      final filters = tester.getRect(find.byKey(const Key('explore-filters')));
      expect(filters.top, greaterThanOrEqualTo(arrival.bottom));
      expect(arrival.width, greaterThan(250));
    },
  );

  testWidgets('las fotos se cargan al tamaño de la pantalla, no completas', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()..seedLodging(),
      initialLocation: '/hostal/l1',
    );
    final photos = tester
        .widgetList<Image>(find.byType(Image))
        .where((image) => image.image is ResizeImage);
    expect(photos, isNotEmpty, reason: 'la galería usa fotos reducidas');
    for (final photo in photos) {
      final width = (photo.image as ResizeImage).width!;
      expect(width, lessThanOrEqualTo(800 * 3), reason: 'ancho de pantalla');
    }
  });

  testWidgets('el filtro de Wifi llega a la búsqueda (parte 8E)', (
    tester,
  ) async {
    final server = await openExplore(tester);
    await tester.tap(find.byKey(const Key('explore-filters')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const Key('filter-wifi')));
    await tester.tap(find.byKey(const Key('filter-wifi')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filters-apply')));
    await tester.pumpAndSettle();

    expect(server.lastQuery!.needsWifi, isTrue);
    expect(find.text('Filtros (1)'), findsOneWidget);
  });

  testWidgets('la ficha muestra las reglas del hostal (parte 8E)', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()
        ..seedLodging(houseRules: 'Solo mayores de 18. Lleva tu DNI.'),
      initialLocation: '/hostal/l1',
    );
    expect(find.byKey(const Key('house-rules')), findsOneWidget);
    expect(find.text('Solo mayores de 18. Lleva tu DNI.'), findsOneWidget);
  });

  testWidgets('sin reglas no hay sección de reglas', (tester) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      explore: FakeExploreServer()..seedLodging(),
      initialLocation: '/hostal/l1',
    );
    expect(find.byKey(const Key('house-rules')), findsNothing);
  });

  group('mapa primero (parte 8G)', () {
    testWidgets('al abrir, el mapa va a donde está el teléfono', (
      tester,
    ) async {
      final location = FakeLocationService(const LatLng(-12.1211, -77.0297));
      final server = await openExplore(tester, location: location);

      expect(location.calls, 1, reason: 'se pide al abrir, sin tocar nada');
      expect(server.lastQuery!.nearMe, isTrue);
      expect(server.lastQuery!.center, const LatLng(-12.1211, -77.0297));
      expect(find.byKey(const Key('my-location-dot')), findsOneWidget);
      expect(find.text('1 hostal con cuarto libre cerca'), findsOneWidget);
      expect(find.byKey(const Key('pin-l1')), findsOneWidget);
      expect(find.text('Miraflores · 850 m'), findsOneWidget);
    });

    testWidgets('sin permiso, el mapa ofrece activar la ubicación sin avisos', (
      tester,
    ) async {
      final location = FakeLocationService();
      await openExplore(tester, location: location);

      expect(find.byKey(const Key('location-off-chip')), findsOneWidget);
      expect(
        find.byType(SnackBar),
        findsNothing,
        reason: 'al abrir, sin avisos',
      );
      expect(find.text('1 hostal con cuarto libre'), findsOneWidget);

      // Ya dio el permiso: toca el aviso y el mapa va a su ubicación.
      location.point = const LatLng(-12.1211, -77.0297);
      await tester.tap(find.byKey(const Key('location-off-chip')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('location-off-chip')), findsNothing);
      expect(find.byKey(const Key('my-location-dot')), findsOneWidget);
    });

    testWidgets('la ubicación se pide una sola vez al abrir', (tester) async {
      final location = FakeLocationService(const LatLng(-12.1211, -77.0297));
      await openExplore(tester, location: location);
      await tester.tap(find.widgetWithText(NavigationDestination, 'Perfil'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, 'Explorar'));
      await tester.pumpAndSettle();
      expect(location.calls, 1);
    });

    testWidgets('al mover el mapa se puede buscar en esa zona', (tester) async {
      final location = FakeLocationService(const LatLng(-12.1211, -77.0297));
      final server = await openExplore(tester, location: location);
      expect(find.byKey(const Key('search-this-area')), findsNothing);

      await tester.drag(find.byType(FlutterMap), const Offset(-300, 0));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('search-this-area')));
      await tester.pumpAndSettle();

      final center = server.lastQuery!.center;
      expect(center.longitude, greaterThan(-77.0297), reason: 'más al este');
      expect(server.lastQuery!.nearMe, isTrue);
      expect(find.byKey(const Key('search-this-area')), findsNothing);
    });

    testWidgets('con tu ubicación, el mapa muestra los hostales cercanos', (
      tester,
    ) async {
      // Uno a 300 m y otro a unos 2.5 km: a zoom de calle solo se vería uno.
      final server = FakeExploreServer()
        ..seedLodging(location: const LatLng(-12.1190, -77.0290))
        ..seedLodging(
          id: 'l2',
          name: 'Hostal Luna',
          location: const LatLng(-12.1430, -77.0200),
          distanceMeters: 2600,
        );
      await openExplore(
        tester,
        explore: server,
        location: FakeLocationService(const LatLng(-12.1211, -77.0297)),
      );

      final map = tester.getRect(find.byType(FlutterMap));
      final visible = Rect.fromLTRB(
        map.left,
        map.top,
        map.right,
        map.top + map.height * 0.58,
      );
      for (final key in ['pin-l1', 'pin-l2', 'my-location-dot']) {
        expect(
          visible.contains(tester.getCenter(find.byKey(Key(key)))),
          isTrue,
          reason: '$key debe verse arriba del panel',
        );
      }
    });

    testWidgets('el mapa es oscuro y cada hostal tiene su ícono', (
      tester,
    ) async {
      await openExplore(tester);
      final map = tester.widget<FlutterMap>(find.byType(FlutterMap));
      expect(map.options.backgroundColor, mapBackground, reason: 'no blanco');
      expect(
        find.descendant(
          of: find.byKey(const Key('pin-l1')),
          matching: find.byIcon(Icons.bed),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('pin-l1')),
          matching: find.text('S/ 30.00'),
        ),
        findsOneWidget,
      );
    });

    testWidgets('las calles del mapa se dibujan en modo oscuro', (
      tester,
    ) async {
      late TileLayer layer;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              layer = const DarkTileLayer().build(context) as TileLayer;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(layer.tileBuilder, darkModeTileBuilder);
    });

    testWidgets('también hay vista de solo lista', (tester) async {
      await openExplore(tester);
      await tester.tap(find.byTooltip('Ver lista'));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterMap), findsNothing);
      expect(find.text('Hostal Sol'), findsOneWidget);
      await tester.tap(find.byTooltip('Ver mapa'));
      await tester.pumpAndSettle();
      expect(find.byType(FlutterMap), findsOneWidget);
    });
  });

  testWidgets('un error ofrece reintentar', (tester) async {
    final server = FakeExploreServer()
      ..seedLodging()
      ..nextFailure = ExploreFailureReason.network;
    await openExplore(tester, explore: server);

    expect(find.textContaining('No hay conexión'), findsOneWidget);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();
    expect(find.text('Hostal Sol'), findsOneWidget);
  });

  testWidgets('los filtros llegan a la búsqueda', (tester) async {
    final server = await openExplore(tester);
    await tester.tap(find.byKey(const Key('explore-filters')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const Key('filter-max-price')), '25');
    await tester.tap(find.text('Jacuzzi').last); // El de la hoja de filtros.
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('filters-apply')));
    await tester.pumpAndSettle();

    expect(server.lastQuery!.maxPriceCents, 2500);
    expect(server.lastQuery!.needsJacuzzi, isTrue);
    expect(find.text('Filtros (2)'), findsOneWidget);
    expect(find.text('No hay cuartos libres'), findsOneWidget);
  });

  testWidgets('cerca de mí usa la ubicación del teléfono', (tester) async {
    final server = await openExplore(
      tester,
      location: FakeLocationService(const LatLng(-12.12, -77.03)),
    );
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();

    expect(server.lastQuery!.nearMe, isTrue);
    expect(server.lastQuery!.center, const LatLng(-12.12, -77.03));
    expect(server.lastQuery!.radiusMeters, 5000);
  });

  testWidgets('sin permiso de ubicación lo explica y no cambia la búsqueda', (
    tester,
  ) async {
    final server = await openExplore(tester, location: FakeLocationService());
    final before = server.queries.length;
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Sin permiso de ubicación'), findsOne);
    expect(server.queries.length, before);
  });

  testWidgets('si el teléfono no da la ubicación, lo dice', (tester) async {
    final server = await openExplore(
      tester,
      location: FakeLocationService(null, LocationProblem.unavailable),
    );
    final before = server.queries.length;
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();

    expect(find.textContaining('no nos dio tu ubicación'), findsOne);
    expect(server.queries.length, before);
  });

  testWidgets('con el permiso bloqueado ofrece abrir los ajustes', (
    tester,
  ) async {
    final location = FakeLocationService(null, LocationProblem.deniedForever);
    await openExplore(tester, location: location);
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();

    expect(find.textContaining('está bloqueado'), findsOne);
    await tester.tap(find.text('Ajustes'));
    await tester.pumpAndSettle();
    expect(location.settingsOpened, 1);
  });

  testWidgets('el aviso con botón se va solo y no tapa otros botones', (
    tester,
  ) async {
    await openExplore(
      tester,
      location: FakeLocationService(null, LocationProblem.deniedForever),
    );
    await tester.tap(find.byTooltip('Cerca de mí'));
    await tester.pumpAndSettle();
    expect(find.textContaining('está bloqueado'), findsOne);

    // Reporte local 7A2: seguía en pantalla más de 40 segundos.
    await tester.pump(const Duration(seconds: 7));
    await tester.pumpAndSettle();
    expect(find.textContaining('está bloqueado'), findsNothing);
  });

  testWidgets('en el mapa, tocar un precio muestra el hostal', (tester) async {
    await openExplore(tester);
    // Explorar abre en el mapa (parte 8G).

    expect(find.byKey(const Key('pin-l1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pin-l1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('result-l1')), findsOneWidget);
  });

  testWidgets('la ficha muestra los cuartos con precio y disponibilidad', (
    tester,
  ) async {
    await openExplore(tester);
    await tester.tap(find.text('Hostal Sol'));
    await tester.pumpAndSettle();

    expect(find.byType(PublicLodgingScreen), findsOneWidget);
    expect(find.text('Av. Larco 123 · Miraflores'), findsOneWidget);
    expect(find.text('Cochera'), findsOneWidget);
    expect(find.text('Para 4 horas · Ahora'), findsOneWidget);
    expect(find.text('S/ 30.00'), findsOneWidget);
    expect(find.text('Ocupado a esa hora'), findsOneWidget);
  });

  testWidgets('el cuarto muestra fotos etiquetadas y sus precios', (
    tester,
  ) async {
    await openExplore(tester);
    await tester.tap(find.text('Hostal Sol'));
    await tester.pumpAndSettle();
    // Los cuartos están debajo de las fotos: se baja hasta verlos.
    await tester.ensureVisible(find.text('Suite'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Suite'));
    await tester.pumpAndSettle();

    expect(find.byType(PublicRoomTypeScreen), findsOneWidget);
    expect(
      find.text('Habitación · 1 de 2'),
      findsOneWidget,
      reason: 'primero la habitación',
    );
    expect(find.text('4 horas'), findsOneWidget);
    expect(find.text('S/ 60.00'), findsOneWidget);
    expect(find.text('Reservar'), findsOneWidget);
  });

  group('formatos', () {
    test('distancia', () {
      expect(formatDistance(350), '350 m');
      expect(formatDistance(2450), '2.5 km');
    });
  });
}
