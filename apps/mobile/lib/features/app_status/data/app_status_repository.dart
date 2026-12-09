import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Lo que el servidor dice de esta versión de la app (parte 9E).
class AppStatus {
  const AppStatus({
    required this.currentBuild,
    required this.minBuild,
    this.updateUrl = '',
  });

  /// Número de compilación de esta app. 0 si no se pudo leer.
  final int currentBuild;

  /// La compilación más vieja que el servidor todavía acepta.
  final int minBuild;

  /// Dónde se descarga la versión nueva. Vacío si no hay un enlace.
  final String updateUrl;

  /// Sin el número propio no se bloquea: es mejor dejar entrar que dejar a
  /// alguien afuera por un error al leerlo.
  bool get mustUpdate => currentBuild > 0 && currentBuild < minBuild;
}

abstract interface class AppStatusRepository {
  Future<AppStatus> load();
}

class SupabaseAppStatusRepository implements AppStatusRepository {
  SupabaseAppStatusRepository(this._client, {Future<int> Function()? readBuild})
    : _readBuild = readBuild ?? platformBuild;

  final sb.SupabaseClient _client;
  final Future<int> Function() _readBuild;

  @override
  Future<AppStatus> load() async {
    final settings = await _client.rpc<Map<String, dynamic>>(
      'get_public_settings',
    );
    return AppStatus(
      currentBuild: await _readBuild(),
      minBuild: (settings['min_app_build'] as num?)?.toInt() ?? 0,
      updateUrl: (settings['update_url'] as String?)?.trim() ?? '',
    );
  }
}

/// Número de compilación de la app instalada (el `+N` de la versión).
Future<int> platformBuild() async {
  try {
    final info = await PackageInfo.fromPlatform();
    return int.tryParse(info.buildNumber) ?? 0;
  } on Object {
    return 0;
  }
}

final appStatusRepositoryProvider = Provider<AppStatusRepository?>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseAppStatusRepository(client);
});

/// Nulo sin servidor o si no se pudo consultar: sin respuesta no se bloquea
/// la app.
final appStatusProvider = FutureProvider<AppStatus?>((ref) async {
  final repository = ref.watch(appStatusRepositoryProvider);
  if (repository == null) return null;
  try {
    return await repository.load();
  } on Object {
    return null;
  }
});
