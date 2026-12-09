import 'dart:async';

import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/business/domain/business_failure.dart';
import 'package:alpaso/features/connection/data/connection_monitor.dart';
import 'package:alpaso/features/connection/domain/network_failure.dart';
import 'package:alpaso/features/explore/data/explore_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

import '../../support/fake_explore.dart';
import '../../support/pump_app.dart';

/// Servidor que responde o no, según la prueba. Cuenta cuántas veces se le
/// preguntó.
class FakeProbe {
  bool online = false;
  int calls = 0;

  Future<bool> call() async {
    calls++;
    return online;
  }
}

Future<(FakeExploreServer, FakeProbe)> openOffline(
  WidgetTester tester, {
  ExploreFailureReason failure = ExploreFailureReason.network,
}) async {
  final server = FakeExploreServer()
    ..seedLodging()
    ..nextFailure = failure;
  final probe = FakeProbe();
  await tester.pumpAlPaso(
    config: demoServerConfig,
    explore: server,
    probe: probe.call,
  );
  return (server, probe);
}

void main() {
  group('qué es falta de conexión', () {
    test('los motivos "sin red" de cada parte de la app', () {
      expect(
        isNetworkFailure(const BookingFailure(BookingFailureReason.network)),
        isTrue,
      );
      expect(
        isNetworkFailure(const ExploreFailure(ExploreFailureReason.network)),
        isTrue,
      );
      expect(
        isNetworkFailure(const BusinessFailure(BusinessFailureReason.network)),
        isTrue,
      );
      expect(
        isNetworkFailure(
          const BookingFailure(BookingFailureReason.noRoomAvailable),
        ),
        isFalse,
      );
    });

    test('una respuesta del servidor o un fallo de la app no lo es', () {
      expect(
        isNetworkFailure(const sb.PostgrestException(message: 'not_owner')),
        isFalse,
      );
      expect(isNetworkFailure(const FormatException('x')), isFalse);
      expect(isNetworkFailure(StateError('x')), isFalse);
      expect(isNetworkFailure(TimeoutException('lento')), isTrue);
      expect(isNetworkFailure(Exception('socket cerrado')), isTrue);
    });
  });

  testWidgets('sin conexión muestra la pantalla común y vuelve sola', (
    tester,
  ) async {
    final (_, probe) = await openOffline(tester);

    expect(find.byKey(const Key('error-offline')), findsOneWidget);
    expect(find.text('Sin conexión'), findsOneWidget);
    expect(find.textContaining('Volveremos a intentar solos'), findsOneWidget);

    // La conexión vuelve: al siguiente intento la búsqueda se repite sola.
    probe.online = true;
    await tester.pump(ConnectionMonitor.firstWait);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('error-offline')), findsNothing);
    expect(find.text('Hostal Sol'), findsOneWidget);
  });

  testWidgets('mientras no responde, cada intento espera más', (tester) async {
    final (_, probe) = await openOffline(tester);

    await tester.pump(const Duration(seconds: 2));
    expect(probe.calls, 1);
    await tester.pump(const Duration(seconds: 3));
    expect(probe.calls, 1, reason: 'el segundo intento es a los 4 s');
    await tester.pump(const Duration(seconds: 1));
    expect(probe.calls, 2);
    await tester.pump(const Duration(seconds: 8));
    expect(probe.calls, 3);
    expect(find.byKey(const Key('error-offline')), findsOneWidget);

    probe.online = true;
    await tester.pump(const Duration(seconds: 16));
    await tester.pumpAndSettle();
    expect(find.text('Hostal Sol'), findsOneWidget);
  });

  testWidgets('el botón reintenta sin esperar', (tester) async {
    final (_, probe) = await openOffline(tester);
    probe.online = true;

    await tester.tap(find.byKey(const Key('error-retry')));
    await tester.pumpAndSettle();

    expect(find.text('Hostal Sol'), findsOneWidget);
    expect(probe.calls, 1);
  });

  testWidgets('otro error no se confunde con falta de conexión', (
    tester,
  ) async {
    final (_, probe) = await openOffline(
      tester,
      failure: ExploreFailureReason.unknown,
    );

    expect(find.byKey(const Key('error-other')), findsOneWidget);
    expect(find.text('Sin conexión'), findsNothing);
    await tester.pump(const Duration(seconds: 10));
    expect(probe.calls, 0, reason: 'no se pregunta por la conexión');
  });
}
