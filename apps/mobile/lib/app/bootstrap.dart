import 'package:alpaso/app/app.dart';
import 'package:alpaso/app/config_error_app.dart';
import 'package:alpaso/app/env/app_config.dart';
import 'package:alpaso/app/providers.dart';
import 'package:alpaso/app/theme/font_licenses.dart';
import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/features/app_status/data/error_reporter.dart';
import 'package:alpaso/features/welcome/data/age_gate.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Arranca la app. Si la configuración es inválida muestra el motivo en vez
/// de abrir a medias.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();

  final AppConfig config;
  try {
    config = AppConfig.fromEnvironment();
  } on AppConfigException catch (error) {
    runApp(ConfigErrorApp(message: error.message));
    return;
  }

  // Con servidor, la sesión se guarda en el teléfono y se recupera al abrir.
  if (config.hasServer) {
    await Supabase.initialize(
      url: config.supabaseUrl,
      publishableKey: config.supabasePublishableKey,
    );
    // Los errores inesperados llegan al panel, sin datos personales
    // (parte 9E).
    final client = Supabase.instance.client;
    final build = await platformBuild();
    installErrorReporter(
      ServerErrorReporter(
        (message, stack) => client.rpc<void>(
          'report_client_error',
          params: {
            'p_message': message,
            'p_stack': stack,
            'p_platform': platformName(),
            'p_app_build': build,
          },
        ),
      ),
    );
  }

  // Las pruebas de navegador necesitan el árbol de accesibilidad desde el
  // primer cuadro para encontrar botones y textos.
  if (const bool.fromEnvironment('FORCE_SEMANTICS')) {
    SemanticsBinding.instance.ensureSemantics();
  }

  // Si en este teléfono ya se confirmó la mayoría de edad (bienvenida).
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        appConfigProvider.overrideWithValue(config),
        ageGateStoreProvider.overrideWithValue(PrefsAgeGateStore(prefs)),
      ],
      // Un error se muestra con un botón para reintentar; no se reintenta a
      // escondidas.
      retry: (retryCount, error) => null,
      child: const AlPasoApp(),
    ),
  );
}
