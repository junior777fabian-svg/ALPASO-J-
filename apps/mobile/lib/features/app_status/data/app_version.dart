import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// Versión instalada, como "0.1.0 (154)": el nombre y el número de
/// compilación (parte 9H). Sirve para que quien prueba diga qué versión tiene
/// y para encontrar los símbolos de esa compilación cuando llega un error.
/// Nula si no se pudo leer.
final appVersionProvider = FutureProvider<String?>((ref) async {
  try {
    final info = await PackageInfo.fromPlatform();
    if (info.version.isEmpty) return null;
    return info.buildNumber.isEmpty
        ? info.version
        : '${info.version} (${info.buildNumber})';
  } on Object {
    return null;
  }
});
