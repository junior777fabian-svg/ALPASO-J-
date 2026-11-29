import 'package:alpaso/features/explore/presentation/explore_screen.dart';
import 'package:alpaso/features/welcome/presentation/welcome_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';

void main() {
  testWidgets('la primera vez se ve la bienvenida', (tester) async {
    await tester.pumpAlPaso(ageGate: FakeAgeGate());
    expect(find.byType(WelcomeScreen), findsOneWidget);
    expect(
      find.text('Al Paso es solo para personas de 18 años o más.'),
      findsOne,
    );
    expect(find.byType(ExploreScreen), findsNothing);
  });

  testWidgets('al confirmar la mayoría de edad entra y no vuelve a preguntar', (
    tester,
  ) async {
    final gate = FakeAgeGate();
    await tester.pumpAlPaso(ageGate: gate);
    await tester.ensureVisible(find.byKey(const Key('welcome-adult')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-adult')));
    await tester.pumpAndSettle();

    expect(find.byType(ExploreScreen), findsOneWidget);
    expect(gate.accepted, isTrue, reason: 'queda guardado en el teléfono');
  });

  testWidgets('un menor de edad no puede seguir', (tester) async {
    final gate = FakeAgeGate();
    await tester.pumpAlPaso(ageGate: gate);
    await tester.ensureVisible(find.byKey(const Key('welcome-minor-action')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('welcome-minor-action')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('welcome-minor')), findsOneWidget);
    expect(find.byKey(const Key('welcome-adult')), findsNothing);
    expect(gate.accepted, isFalse);
  });

  testWidgets('sin confirmar, ninguna dirección se salta la bienvenida', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      ageGate: FakeAgeGate(),
      initialLocation: '/reservas',
    );
    expect(find.byType(WelcomeScreen), findsOneWidget);
  });

  testWidgets('ya confirmada, la bienvenida no se vuelve a mostrar', (
    tester,
  ) async {
    await tester.pumpAlPaso(initialLocation: '/bienvenida');
    expect(find.byType(WelcomeScreen), findsNothing);
    expect(find.byType(ExploreScreen), findsOneWidget);
  });
}
