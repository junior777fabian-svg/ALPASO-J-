@Tags(['server'])
library;

import 'dart:convert';
import 'dart:io';

import 'package:alpaso/features/auth/data/auth_repository.dart';
import 'package:alpaso/features/auth/domain/auth_failure.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

/// El buzón del servidor local: mailpit, o tools/mail-sink.sh donde no se
/// puede descargar (parte 9B).
const _mailbox = String.fromEnvironment(
  'MAILBOX_URL',
  defaultValue: 'http://127.0.0.1:54324',
);

Matcher _failsWith(AuthFailureReason reason) =>
    throwsA(isA<AuthFailure>().having((f) => f.reason, 'reason', reason));

Future<Object?> _getJson(String path) async {
  final client = HttpClient();
  try {
    final request = await client.getUrl(Uri.parse('$_mailbox$path'));
    final response = await request.close();
    return jsonDecode(await response.transform(utf8.decoder).join());
  } finally {
    client.close();
  }
}

Future<List<Map<String, dynamic>>> _mailsTo(String email) async {
  final query = Uri.encodeQueryComponent('to:"$email"');
  final found = await _getJson('/api/v1/search?query=$query') as Map;
  return (found['messages'] as List).cast<Map<String, dynamic>>();
}

/// El código del último correo que llegó a [email]. Espera hasta 5 segundos.
Future<String> _latestCode(String email, {int previous = 0}) async {
  for (var i = 0; i < 25; i++) {
    final mails = await _mailsTo(email);
    if (mails.length > previous) {
      final mail =
          await _getJson('/api/v1/message/${mails.first['ID']}') as Map;
      expect(mail['Subject'], 'Tu código de Al Paso');
      final code = RegExp(r'\b\d{6}\b').firstMatch(mail['Text'] as String);
      return code!.group(0)!;
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  fail('No llegó el correo a $email');
}

/// Guarda en memoria el verificador del flujo PKCE, como el teléfono.
class _MemoryStorage extends GotrueAsyncStorage {
  final _items = <String, String>{};

  @override
  Future<String?> getItem({required String key}) async => _items[key];

  @override
  Future<void> removeItem({required String key}) async => _items.remove(key);

  @override
  Future<void> setItem({required String key, required String value}) async =>
      _items[key] = value;
}

void main() {
  final run = DateTime.now().microsecondsSinceEpoch;
  String email(String name) => '$name.$run@example.test';
  const password = 'Clave-de-prueba-1';

  group(
    'contraseñas contra el servidor (9B)',
    skip: serverUrl.isEmpty ? 'sin servidor' : null,
    () {
      setUpAll(() async {
        try {
          await _getJson('/api/v1/messages');
        } on Object catch (error) {
          fail(
            'No responde el buzón local en $_mailbox ($error). '
            '`npm run server:start` incluye mailpit; si no se puede '
            'descargar, inicia tools/mail-sink.sh.',
          );
        }
      });

      test(
        'el código del correo abre la sesión y la contraseña nueva sirve',
        () async {
          final client = phone();
          addTearDown(client.dispose);
          final auth = SupabaseAuthRepository(client.auth);
          final user = await auth.signUp(
            email: email('olvido'),
            password: password,
            fullName: 'Olvido',
          );
          await auth.signOut();

          await auth.sendPasswordResetCode('  ${email('olvido')} ');
          final code = await _latestCode(email('olvido'));

          final wrong = code == '000000' ? '111111' : '000000';
          await expectLater(
            auth.verifyPasswordResetCode(email: email('olvido'), code: wrong),
            _failsWith(AuthFailureReason.wrongCode),
          );
          expect(auth.currentUser, isNull);

          final back = await auth.verifyPasswordResetCode(
            email: email('olvido'),
            code: code,
          );
          expect(back.id, user.id);
          // Quien entró con el código no necesita la contraseña anterior.
          await auth.setNewPassword('Clave-nueva-1');
          await auth.signOut();

          await expectLater(
            auth.signIn(email: email('olvido'), password: password),
            _failsWith(AuthFailureReason.invalidCredentials),
          );
          final again = await auth.signIn(
            email: email('olvido'),
            password: 'Clave-nueva-1',
          );
          expect(again.id, user.id);

          // El código sirve una sola vez.
          await auth.signOut();
          await expectLater(
            auth.verifyPasswordResetCode(email: email('olvido'), code: code),
            _failsWith(AuthFailureReason.wrongCode),
          );
        },
      );

      test('con el flujo PKCE de la app también funciona', () async {
        final setup = phone();
        addTearDown(setup.dispose);
        await SupabaseAuthRepository(setup.auth)
            .signUp(email: email('pkce'), password: password, fullName: 'Pkce');

        final client = SupabaseClient(
          serverUrl,
          publishableKey,
          authOptions: AuthClientOptions(
            autoRefreshToken: false,
            pkceAsyncStorage: _MemoryStorage(),
          ),
        );
        addTearDown(client.dispose);
        final auth = SupabaseAuthRepository(client.auth);
        await auth.sendPasswordResetCode(email('pkce'));
        final code = await _latestCode(email('pkce'));
        await auth.verifyPasswordResetCode(email: email('pkce'), code: code);
        await auth.setNewPassword('Clave-nueva-2');
        await auth.signOut();
        await auth.signIn(email: email('pkce'), password: 'Clave-nueva-2');
      });

      test('un correo sin cuenta responde igual y no recibe nada', () async {
        final client = phone();
        addTearDown(client.dispose);
        await SupabaseAuthRepository(client.auth)
            .sendPasswordResetCode(email('nadie'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
        expect(await _mailsTo(email('nadie')), isEmpty);
      });

      test('cambiar la contraseña exige la actual en el servidor', () async {
        final client = phone();
        addTearDown(client.dispose);
        final auth = SupabaseAuthRepository(client.auth);
        await auth.signUp(
          email: email('cambio'),
          password: password,
          fullName: 'Cambio',
        );

        // Sin la actual, el servidor no lo acepta aunque la app lo intente.
        await expectLater(
          client.auth.updateUser(UserAttributes(password: 'Clave-nueva-3')),
          throwsA(
            isA<AuthException>().having(
              (e) => e.code,
              'code',
              'current_password_required',
            ),
          ),
        );
        await expectLater(
          auth.changePassword(
            currentPassword: 'otra-cosa-1',
            newPassword: 'Clave-nueva-3',
          ),
          _failsWith(AuthFailureReason.wrongCurrentPassword),
        );
        await expectLater(
          auth.changePassword(currentPassword: password, newPassword: password),
          _failsWith(AuthFailureReason.samePassword),
        );
        await auth.changePassword(
          currentPassword: password,
          newPassword: 'Clave-nueva-3',
        );
        await auth.signOut();
        await auth.signIn(email: email('cambio'), password: 'Clave-nueva-3');
      });
    },
  );
}
