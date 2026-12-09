import 'package:alpaso/features/app_status/data/error_reporter.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _Collect implements ErrorReporter {
  final got = <String>[];

  @override
  void report(Object error, StackTrace? stack) => got.add('$error');
}

void main() {
  group('sin datos personales', () {
    test('quita correos, sesiones, identificadores, teléfonos y códigos', () {
      const token =
          'eyJhbGciOiJIUzI1NiJ9.eyJzdWIiOiIxMjMifQ.c2lnbmF0dXJhLWZhbHNh';
      final text = scrubPersonalData(
        'Fallo para ana.perez+1@correo.pe con $token '
        'en 3f2b1c9e-0d4a-4b7e-9c1d-2a3b4c5d6e7f, '
        'llamó al +51 987 654 321 con el código K7P2M9QA',
      );

      expect(text, isNot(contains('ana.perez')));
      expect(text, isNot(contains('eyJ')));
      expect(text, isNot(contains('3f2b1c9e')));
      expect(text, isNot(contains('987')));
      expect(text, isNot(contains('K7P2M9QA')));
      expect(
        text,
        'Fallo para <correo> con <sesión> en <id>, '
        'llamó al <número> con el código <código>',
      );
    });

    test('deja lo que sirve para encontrar el error', () {
      const message =
          'RangeError (index): Invalid value: Not in inclusive range 0..2: 5';
      expect(scrubPersonalData(message), message);
      const frame = '#0 _Body.build (package:alpaso/a/b.dart:123:45)';
      expect(scrubPersonalData(frame), frame);
    });
  });

  group('envío', () {
    test('junta los repetidos y no pasa del tope', () async {
      final sent = <String>[];
      final reporter = ServerErrorReporter((message, stack) async {
        sent.add(message);
      }, maxPerSession: 2);

      reporter
        ..report(StateError('uno'), null)
        ..report(StateError('uno'), null)
        ..report(StateError('dos'), null)
        ..report(StateError('tres'), null);
      await Future<void>.delayed(Duration.zero);

      expect(sent, ['Bad state: uno', 'Bad state: dos']);
    });

    test('si no puede enviar, no falla', () async {
      final reporter = ServerErrorReporter(
        (message, stack) async => throw Exception('sin conexión'),
      );
      expect(() => reporter.report(StateError('x'), null), returnsNormally);
      await Future<void>.delayed(Duration.zero);
    });

    test('envía solo el comienzo de la pila', () async {
      String? sentStack;
      final reporter = ServerErrorReporter((message, stack) async {
        sentStack = stack;
      });
      final stack = StackTrace.fromString(
        [for (var i = 0; i < 30; i++) '#$i frame$i (package:alpaso/x.dart)']
            .join('\n'),
      );
      reporter.report(StateError('pila'), stack);
      await Future<void>.delayed(Duration.zero);

      expect(sentStack!.split('\n'), hasLength(12));
      expect(sentStack, startsWith('#0 frame0'));
    });
  });

  test('los errores que nadie atrapó llegan al envío', () {
    final original = FlutterError.onError;
    final dispatcher = PlatformDispatcher.instance;
    final originalPlatform = dispatcher.onError;
    addTearDown(() {
      FlutterError.onError = original;
      dispatcher.onError = originalPlatform;
    });
    // Sin imprimir el error de prueba en la consola.
    FlutterError.onError = (_) {};
    dispatcher.onError = null;

    final collect = _Collect();
    installErrorReporter(collect);
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('al dibujar')),
    );
    FlutterError.onError!(
      FlutterErrorDetails(exception: StateError('silencioso'), silent: true),
    );
    dispatcher.onError!(StateError('en segundo plano'), StackTrace.empty);

    expect(collect.got, [
      'Bad state: al dibujar',
      'Bad state: en segundo plano',
    ]);
  });
}
