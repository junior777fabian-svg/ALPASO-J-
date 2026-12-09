@Tags(['server'])
library;

import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/features/app_status/data/error_reporter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'server_support.dart';

void main() {
  final run = DateTime.now().microsecondsSinceEpoch;
  // Solo letras: un número largo se borraría como si fuera un teléfono.
  final mark = String.fromCharCodes(
    '$run'.codeUnits.map((c) => c - 0x30 + 0x61),
  );

  group(
    'versión mínima y errores contra el servidor',
    skip: hasAdminServer ? null : 'sin servidor o sin llave',
    () {
      late SupabaseClient visitor;
      late SupabaseClient admin;

      setUpAll(() {
        visitor = phone();
        admin = phone(secretKey);
      });

      tearDownAll(() async {
        await visitor.dispose();
        await admin.dispose();
      });

      test('sin cuenta se lee la versión mínima', () async {
        final status = await SupabaseAppStatusRepository(
          visitor,
          readBuild: () async => 1,
        ).load();
        expect(status.minBuild, greaterThanOrEqualTo(1));
        expect(status.updateUrl, isEmpty);
        expect(status.mustUpdate, isFalse);
      });

      test('un error llega al panel sin datos personales', () async {
        // El mismo envío que arma la app al arrancar.
        final reporter = ServerErrorReporter(
          (message, stack) => visitor.rpc<void>(
            'report_client_error',
            params: {
              'p_message': message,
              'p_stack': stack,
              'p_platform': 'android',
              'p_app_build': 7,
            },
          ),
        );
        reporter.report(
          StateError('prueba $mark de ana@correo.pe'),
          StackTrace.current,
        );
        await Future<void>.delayed(const Duration(seconds: 1));

        final rows = await admin.rpc<List<dynamic>>('admin_list_client_errors');
        final row = rows.cast<Map<String, dynamic>>().firstWhere(
          (r) => (r['message'] as String).contains(mark),
        );
        expect(row['message'], 'Bad state: prueba $mark de <correo>');
        expect(row['platform'], 'android');
        expect(row['app_build'], 7);
        expect(row['occurrences'], 1);
      });

      test('una cuenta cliente no ve los errores', () async {
        final ana = await adultAccount('ana.errores.$run@example.test');
        await expectLater(
          ana.rpc<List<dynamic>>('admin_list_client_errors'),
          throwsA(isA<PostgrestException>()),
        );
        await ana.dispose();
      });
    },
  );
}
