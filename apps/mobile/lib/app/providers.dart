import 'package:alpaso/app/env/app_config.dart';
import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/features/welcome/data/age_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Configuración validada. `bootstrap` la entrega al arrancar; las pruebas la
/// reemplazan con la que necesiten.
final appConfigProvider = Provider<AppConfig>(
  (ref) => throw UnimplementedError('appConfigProvider se define al arrancar'),
);

final routerProvider = Provider<GoRouter>((ref) {
  // El enrutador se crea una vez; cuando se confirma la mayoría de edad,
  // vuelve a evaluar adónde ir.
  final accepted = ValueNotifier<bool>(ref.read(ageAcceptedProvider));
  ref.listen(ageAcceptedProvider, (_, next) => accepted.value = next);
  final router = buildRouter(
    ageAccepted: () => accepted.value,
    refresh: accepted,
  );
  ref.onDispose(() {
    router.dispose();
    accepted.dispose();
  });
  return router;
});
