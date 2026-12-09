import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/features/explore/presentation/explore_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';

class FakeAppStatus implements AppStatusRepository {
  FakeAppStatus(this.status);

  AppStatus? status;
  int loads = 0;

  @override
  Future<AppStatus> load() async {
    loads++;
    final value = status;
    if (value == null) throw Exception('sin conexión');
    return value;
  }
}

void main() {
  testWidgets('una versión vieja pide actualizar y no deja seguir', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpAlPaso(
      config: demoServerConfig,
      appStatus: FakeAppStatus(
        const AppStatus(
          currentBuild: 3,
          minBuild: 5,
          updateUrl: 'https://alpaso.example/apk',
        ),
      ),
      openedLinks: opened,
    );

    expect(find.byKey(const Key('update-required')), findsOneWidget);
    expect(find.text('Actualiza Al Paso'), findsOneWidget);
    expect(find.textContaining('Tu versión: 3. Mínima: 5.'), findsOneWidget);
    expect(find.byType(ExploreScreen), findsNothing);

    await tester.tap(find.byKey(const Key('update-download')));
    await tester.pumpAndSettle();
    expect(opened, [Uri.parse('https://alpaso.example/apk')]);
  });

  testWidgets('sin enlace, pide la versión a quien invitó a probar', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      appStatus: FakeAppStatus(const AppStatus(currentBuild: 1, minBuild: 2)),
    );

    expect(find.byKey(const Key('update-ask')), findsOneWidget);
    expect(find.byKey(const Key('update-download')), findsNothing);
  });

  testWidgets('una versión al día entra normal', (tester) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      appStatus: FakeAppStatus(const AppStatus(currentBuild: 5, minBuild: 5)),
    );

    expect(find.byKey(const Key('update-required')), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);
  });

  testWidgets('si no se puede consultar o leer la versión, no bloquea', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      appStatus: FakeAppStatus(null),
    );
    expect(find.byKey(const Key('update-required')), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);

    expect(
      const AppStatus(currentBuild: 0, minBuild: 9).mustUpdate,
      isFalse,
      reason: 'sin el número propio no se bloquea',
    );
  });

  testWidgets('al volver al frente se vuelve a consultar', (tester) async {
    final fake = FakeAppStatus(const AppStatus(currentBuild: 4, minBuild: 4));
    await tester.pumpAlPaso(config: demoServerConfig, appStatus: fake);
    expect(find.byType(ExploreScreen), findsOneWidget);

    // Mientras la app estaba atrás, el servidor subió la versión mínima.
    fake.status = const AppStatus(currentBuild: 4, minBuild: 6);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();

    expect(fake.loads, 2);
    expect(find.byKey(const Key('update-required')), findsOneWidget);
  });
}
