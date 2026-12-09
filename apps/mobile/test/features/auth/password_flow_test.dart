import 'package:alpaso/features/auth/presentation/password_screens.dart';
import 'package:alpaso/features/profile/presentation/profile_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_account.dart';
import '../../support/pump_app.dart';

Finder tab(String label) => find.widgetWithText(NavigationDestination, label);

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.ensureVisible(find.byKey(Key(key)));
  await tester.tap(find.byKey(Key(key)));
  await tester.pumpAndSettle();
}

/// Abre "¿Olvidaste tu contraseña?" desde Iniciar sesión, con el correo ya
/// escrito.
Future<void> openReset(WidgetTester tester, FakeAccountServer server) async {
  await tester.pumpAlPaso(config: demoServerConfig, server: server);
  await tester.tap(tab('Perfil'));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Iniciar sesión'));
  await tester.pumpAndSettle();
  await tester.enterText(find.byKey(const Key('auth-email')), 'ana@correo.pe');
  await tapKey(tester, 'auth-forgot');
  expect(find.byType(PasswordResetScreen), findsOneWidget);
}

Future<void> fillCode(
  WidgetTester tester, {
  required String code,
  required String password,
}) async {
  await tester.enterText(find.byKey(const Key('reset-code')), code);
  await tester.enterText(find.byKey(const Key('reset-new-password')), password);
  await tapKey(tester, 'auth-submit');
}

FakeAccountServer seeded() => FakeAccountServer()
  ..seed(email: 'ana@correo.pe', password: 'clave-vieja-1', fullName: 'Ana');

void main() {
  group('olvidé mi contraseña', () {
    testWidgets('con el código del correo crea una nueva y entra', (
      tester,
    ) async {
      final server = seeded();
      await openReset(tester, server);

      // El correo que ya se escribió al intentar entrar.
      final email = tester.widget<TextFormField>(
        find.byKey(const Key('reset-email')),
      );
      expect(email.controller!.text, 'ana@correo.pe');
      await tapKey(tester, 'auth-submit');
      expect(server.resetRequests, ['ana@correo.pe']);
      expect(find.byKey(const Key('reset-sent')), findsOneWidget);
      expect(find.textContaining('carpeta de spam'), findsOneWidget);

      // Un código equivocado no entra.
      await fillCode(tester, code: '000000', password: 'clave-nueva-1');
      expect(
        find.text('El código no es correcto o ya venció.'),
        findsOneWidget,
      );
      expect(server.currentUser, isNull);

      await fillCode(
        tester,
        code: FakeAccountServer.resetCode,
        password: 'clave-nueva-1',
      );
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(find.byKey(const Key('profile-email')), findsOneWidget);
      expect(
        find.text('Listo. Tu contraseña cambió y ya entraste a tu cuenta.'),
        findsOneWidget,
      );
      expect(server.passwordOf('ana@correo.pe'), 'clave-nueva-1');
    });

    testWidgets('valida el correo, el código y el largo sin llamar al '
        'servidor', (tester) async {
      final server = seeded();
      await openReset(tester, server);
      await tester.enterText(find.byKey(const Key('reset-email')), 'ana');
      await tapKey(tester, 'auth-submit');
      expect(find.text('Escribe un correo válido.'), findsOneWidget);
      expect(server.resetRequests, isEmpty);

      await tester.enterText(
        find.byKey(const Key('reset-email')),
        'ana@correo.pe',
      );
      await tapKey(tester, 'auth-submit');
      await fillCode(tester, code: '123', password: 'corta');
      expect(find.text('Escribe los 6 dígitos del código.'), findsOneWidget);
      expect(
        find.text('La contraseña debe tener al menos 8 caracteres.'),
        findsOneWidget,
      );
      expect(server.currentUser, isNull);
    });

    testWidgets('si la nueva es igual a la anterior, se corrige sin pedir '
        'otro código', (tester) async {
      final server = seeded();
      await openReset(tester, server);
      await tapKey(tester, 'auth-submit');

      await fillCode(
        tester,
        code: FakeAccountServer.resetCode,
        password: 'clave-vieja-1',
      );
      expect(
        find.text(
          'La contraseña nueva es igual a la que ya tenías. Elige otra.',
        ),
        findsOneWidget,
      );
      // El código ya se usó: queda bloqueado y no se ofrece reenviarlo.
      final code = tester.widget<TextFormField>(
        find.byKey(const Key('reset-code')),
      );
      expect(code.enabled, isFalse);
      expect(find.byKey(const Key('reset-resend')), findsNothing);

      await tester.enterText(
        find.byKey(const Key('reset-new-password')),
        'clave-nueva-2',
      );
      await tapKey(tester, 'auth-submit');
      expect(find.byType(ProfileScreen), findsOneWidget);
      expect(server.passwordOf('ana@correo.pe'), 'clave-nueva-2');
    });

    testWidgets('reenvía el código y permite usar otro correo', (tester) async {
      final server = seeded();
      await openReset(tester, server);
      await tapKey(tester, 'auth-submit');
      await tapKey(tester, 'reset-resend');
      expect(server.resetRequests, ['ana@correo.pe', 'ana@correo.pe']);
      expect(find.text('Te enviamos otro código.'), findsOneWidget);

      await tester.tap(find.text('Usar otro correo'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('reset-email')), findsOneWidget);
    });
  });

  group('cambiar contraseña', () {
    Future<FakeAccountServer> openChange(WidgetTester tester) async {
      final server = seeded();
      server.currentUser = server.seed(
        email: 'luis@correo.pe',
        password: 'clave-actual-1',
        fullName: 'Luis',
      );
      await tester.pumpAlPaso(config: demoServerConfig, server: server);
      await tester.tap(tab('Perfil'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('profile-change-password')),
        200,
        scrollable: find.byType(Scrollable).hitTestable().first,
      );
      await tapKey(tester, 'profile-change-password');
      expect(find.byType(ChangePasswordScreen), findsOneWidget);
      return server;
    }

    Future<void> fill(
      WidgetTester tester, {
      required String current,
      required String next,
    }) async {
      await tester.enterText(
        find.byKey(const Key('change-current-password')),
        current,
      );
      await tester.enterText(
        find.byKey(const Key('change-new-password')),
        next,
      );
      await tapKey(tester, 'auth-submit');
    }

    testWidgets('pide la actual correcta y guarda la nueva', (tester) async {
      final server = await openChange(tester);

      await fill(tester, current: 'otra-cosa-1', next: 'clave-nueva-1');
      expect(find.text('La contraseña actual no es correcta.'), findsOneWidget);
      expect(server.passwordOf('luis@correo.pe'), 'clave-actual-1');

      await fill(tester, current: 'clave-actual-1', next: 'clave-actual-1');
      expect(
        find.text(
          'La contraseña nueva es igual a la que ya tenías. Elige otra.',
        ),
        findsOneWidget,
      );

      await fill(tester, current: 'clave-actual-1', next: 'clave-nueva-1');
      expect(find.byType(ChangePasswordScreen), findsNothing);
      expect(find.text('Tu contraseña cambió.'), findsOneWidget);
      expect(server.passwordOf('luis@correo.pe'), 'clave-nueva-1');
    });

    testWidgets('valida sin llamar al servidor', (tester) async {
      final server = await openChange(tester);
      await fill(tester, current: '', next: 'corta');
      expect(find.text('Escribe tu contraseña.'), findsOneWidget);
      expect(
        find.text('La contraseña debe tener al menos 8 caracteres.'),
        findsOneWidget,
      );
      expect(server.passwordOf('luis@correo.pe'), 'clave-actual-1');
    });

    testWidgets('si no recuerda la actual, va a crear una con el código del '
        'correo', (tester) async {
      await openChange(tester);
      await tapKey(tester, 'change-forgot');
      expect(find.byType(PasswordResetScreen), findsOneWidget);
      final email = tester.widget<TextFormField>(
        find.byKey(const Key('reset-email')),
      );
      expect(email.controller!.text, 'luis@correo.pe');
    });
  });
}
