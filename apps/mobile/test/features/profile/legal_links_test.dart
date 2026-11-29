import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/pump_app.dart';

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.scrollUntilVisible(
    finder,
    200,
    scrollable: find.byType(Scrollable).hitTestable().first,
  );
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('sin sesión, el perfil abre la política de privacidad', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpAlPaso(
      config: demoSiteConfig,
      openedLinks: opened,
      initialLocation: '/perfil',
    );
    expect(find.byKey(const Key('legal-links')), findsOneWidget);
    await tapVisible(tester, find.text('Política de privacidad'));
    expect(opened, [Uri.parse('http://127.0.0.1:8790/privacidad.html')]);
  });

  testWidgets('con sesión también están los documentos', (tester) async {
    final accounts = FakeAccountServer();
    accounts.currentUser = accounts.seed(email: 'a@b.pe', password: 'x');
    final opened = <Uri>[];
    await tester.pumpAlPaso(
      config: demoSiteConfig,
      server: accounts,
      openedLinks: opened,
      initialLocation: '/perfil',
    );
    await tapVisible(tester, find.text('Términos y condiciones'));
    await tapVisible(tester, find.text('Libro de Reclamaciones'));
    expect(opened.map((u) => u.path), [
      '/terminos.html',
      '/libro-de-reclamaciones.html',
    ]);
  });

  testWidgets('Ayuda lleva al Libro de Reclamaciones', (tester) async {
    final accounts = FakeAccountServer();
    accounts.currentUser = accounts.seed(email: 'a@b.pe', password: 'x');
    final opened = <Uri>[];
    await tester.pumpAlPaso(
      config: demoSiteConfig,
      server: accounts,
      openedLinks: opened,
      initialLocation: '/ayuda',
    );
    await tester.tap(find.byKey(const Key('support-complaints-book')));
    await tester.pumpAndSettle();
    expect(opened.single.path, '/libro-de-reclamaciones.html');
  });

  testWidgets('sin la dirección de las páginas, no se muestran', (
    tester,
  ) async {
    await tester.pumpAlPaso(
      config: demoServerConfig,
      initialLocation: '/perfil',
    );
    expect(find.byKey(const Key('legal-links')), findsNothing);
  });
}
