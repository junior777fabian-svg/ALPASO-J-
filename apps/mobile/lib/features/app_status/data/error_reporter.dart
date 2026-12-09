import 'dart:async';

import 'package:flutter/foundation.dart';

/// Envía los errores inesperados de la app al servidor (parte 9E).
abstract interface class ErrorReporter {
  void report(Object error, StackTrace? stack);
}

/// Manda un error ya limpio. Si falla (sin conexión), el error se pierde.
typedef ErrorSender = Future<void> Function(String message, String stack);

/// Quita datos personales antes de enviar, junta los repetidos y manda como
/// mucho [maxPerSession] errores distintos por cada vez que se abre la app.
class ServerErrorReporter implements ErrorReporter {
  ServerErrorReporter(this._send, {this.maxPerSession = 20});

  final ErrorSender _send;
  final int maxPerSession;
  final _sent = <String>{};

  @override
  void report(Object error, StackTrace? stack) {
    if (_sent.length >= maxPerSession) return;
    final message = scrubPersonalData(_describe(error));
    final trace = scrubPersonalData(shortStack(stack));
    if (message.isEmpty || !_sent.add('$message\n$trace')) return;
    unawaited(_safeSend(message, trace));
  }

  Future<void> _safeSend(String message, String trace) async {
    try {
      await _send(message, trace);
    } on Object {
      // Nunca un error al informar otro error.
    }
  }

  static String _describe(Object error) {
    final text = '$error'.trim();
    return text.length > 500 ? text.substring(0, 500) : text;
  }
}

/// Las primeras líneas de la pila, que dicen dónde pasó.
String shortStack(StackTrace? stack, {int lines = 12}) {
  if (stack == null) return '';
  return '$stack'
      .split('\n')
      .map((line) => line.trimRight())
      .where((line) => line.isNotEmpty)
      .take(lines)
      .join('\n');
}

/// Reemplaza lo que podría identificar a una persona o dar acceso:
/// sesiones, correos, identificadores, teléfonos y códigos de reserva.
String scrubPersonalData(String text) => text
    .replaceAll(
      RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+(\.[A-Za-z0-9_-]+)?'),
      '<sesión>',
    )
    .replaceAll(RegExp(r'[\w.+-]+@[\w-]+(\.[\w-]+)+'), '<correo>')
    .replaceAll(
      RegExp(
        '[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-'
        '[0-9a-fA-F]{4}-[0-9a-fA-F]{12}',
      ),
      '<id>',
    )
    .replaceAll(RegExp(r'\+?\d[\d \-]{6,}\d'), '<número>')
    .replaceAll(
      RegExp(r'\b(?=[A-Z0-9]*\d)(?=[A-Z0-9]*[A-Z])[A-Z0-9]{8}\b'),
      '<código>',
    );

/// Nombre de la plataforma como lo guarda el servidor.
String platformName() {
  if (kIsWeb) return 'web';
  return switch (defaultTargetPlatform) {
    TargetPlatform.android => 'android',
    TargetPlatform.iOS => 'ios',
    _ => 'other',
  };
}

/// Envía al [reporter] los errores que nadie atrapó: los del dibujo de la
/// pantalla y los de tareas en segundo plano. Se siguen mostrando como
/// antes en la consola.
void installErrorReporter(ErrorReporter reporter) {
  final previous = FlutterError.onError;
  FlutterError.onError = (details) {
    previous?.call(details);
    if (!details.silent) reporter.report(details.exception, details.stack);
  };
  final dispatcher = PlatformDispatcher.instance;
  final previousPlatform = dispatcher.onError;
  dispatcher.onError = (error, stack) {
    reporter.report(error, stack);
    return previousPlatform?.call(error, stack) ?? false;
  };
}
