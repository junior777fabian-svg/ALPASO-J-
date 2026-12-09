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
    final trace = scrubStack(shortStack(stack));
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
  return stableStack('$stack')
      .split('\n')
      .map((line) => line.trimRight())
      .where((line) => line.isNotEmpty)
      .take(lines)
      .join('\n');
}

/// Línea de una pila de la app ofuscada: `#00 abs <dirección>` y, después,
/// lo que no cambia entre aperturas (`virt` y el desplazamiento).
final _addressFrame = RegExp(
  r'^#(\d+) abs [0-9a-f]+((?: virt [0-9a-f]+)?(?: [A-Za-z_]\w*\+0x[0-9a-f]+)?)$',
);

/// Lo que sirve para traducir la pila: sistema, procesador, compilación y
/// dónde la app esperaba una tarea.
final _addressHeader = RegExp(
  r"^(os: \w+ arch: \w+ comp: \w+ sim: \w+|build_id: '[0-9a-f]+'|<asynchronous suspension>)$",
);

/// El APK ofuscado (parte 9H) no tiene nombres en la pila sino direcciones,
/// y algunas cambian cada vez que se abre la app (proceso, hilo y dónde se
/// cargó). Se dejan solo las que no cambian, para que el mismo error se
/// junte en una fila y se pueda traducir con `flutter symbolize` y los
/// símbolos de esa compilación (docs/FIRMA-ANDROID.md).
String stableStack(String stack) {
  if (!stack.contains('build_id:')) return stack;
  final kept = <String>[];
  for (final raw in stack.split('\n')) {
    final line = raw.trim();
    final frame = _addressFrame.firstMatch(line);
    if (frame != null) {
      kept.add('#${frame[1]} abs 0${frame[2]}');
    } else if (_addressHeader.hasMatch(line)) {
      kept.add(line);
    }
  }
  return kept.join('\n');
}

/// Limpia la pila como [scrubPersonalData], sin tocar las direcciones de una
/// pila ofuscada: son solo números en hexadecimal y, cambiadas, ya no se
/// podrían traducir.
String scrubStack(String stack) => stack
    .split('\n')
    .map(
      (line) => _addressFrame.hasMatch(line) || _addressHeader.hasMatch(line)
          ? line
          : scrubPersonalData(line),
    )
    .join('\n');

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
