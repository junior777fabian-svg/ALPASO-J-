import 'dart:async';

import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ConnectionStatus { online, offline }

/// Pregunta al servidor si responde. Las pruebas la reemplazan.
typedef ConnectionProbe = Future<bool> Function();

final connectionProbeProvider = Provider<ConnectionProbe>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return () async {
    if (client == null) return true;
    try {
      // La consulta más liviana que el servidor responde sin cuenta.
      await client
          .rpc<Map<String, dynamic>>('get_public_settings')
          .timeout(const Duration(seconds: 6));
      return true;
    } on Object {
      return false;
    }
  };
});

/// Estado de la conexión con el servidor (parte 9E).
///
/// Una pantalla que no pudo cargar por falta de conexión avisa con
/// [reportOffline]. Desde ahí se pregunta al servidor cada vez con más
/// espacio (2, 4, 8, 16 y luego cada 30 segundos) hasta que responde; en ese
/// momento el estado vuelve a [ConnectionStatus.online] y las pantallas que
/// esperaban se recargan solas.
class ConnectionMonitor extends Notifier<ConnectionStatus> {
  static const firstWait = Duration(seconds: 2);
  static const maxWait = Duration(seconds: 30);

  Timer? _timer;
  Duration _wait = firstWait;
  bool _probing = false;
  final _sinceOnline = Stopwatch();

  @override
  ConnectionStatus build() {
    ref.onDispose(() => _timer?.cancel());
    return ConnectionStatus.online;
  }

  bool get isOffline => state == ConnectionStatus.offline;

  void reportOffline() {
    if (isOffline) return;
    state = ConnectionStatus.offline;
    // Si la conexión volvió hace poco y otra vez falla, no se insiste más
    // seguido: la espera sigue creciendo.
    if (!_sinceOnline.isRunning ||
        _sinceOnline.elapsed > const Duration(minutes: 1)) {
      _wait = firstWait;
    }
    _schedule();
  }

  /// Pregunta ya, sin esperar el próximo intento.
  Future<void> retryNow() async {
    if (!isOffline) return;
    _timer?.cancel();
    await _probe();
  }

  void _schedule() {
    _timer?.cancel();
    _timer = Timer(_wait, _probe);
    final next = _wait * 2;
    _wait = next > maxWait ? maxWait : next;
  }

  Future<void> _probe() async {
    if (_probing || !isOffline) return;
    _probing = true;
    final ok = await ref.read(connectionProbeProvider)();
    _probing = false;
    if (!ref.mounted || !isOffline) return;
    if (ok) {
      _timer?.cancel();
      _sinceOnline
        ..reset()
        ..start();
      state = ConnectionStatus.online;
    } else {
      _schedule();
    }
  }
}

final connectionProvider =
    NotifierProvider<ConnectionMonitor, ConnectionStatus>(
      ConnectionMonitor.new,
    );
