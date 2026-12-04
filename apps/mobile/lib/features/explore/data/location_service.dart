import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

/// Por qué no se obtuvo la ubicación.
enum LocationProblem {
  /// El GPS o la ubicación del teléfono están apagados.
  serviceOff,

  /// La persona no dio permiso.
  denied,

  /// El permiso quedó bloqueado: solo se cambia en los ajustes.
  deniedForever,

  /// Hubo permiso, pero el teléfono no dio una posición a tiempo.
  unavailable,
}

/// La ubicación o el motivo por el que no se obtuvo.
class LocationResult {
  const LocationResult.found(LatLng this.point) : problem = null;
  const LocationResult.failed(LocationProblem this.problem) : point = null;

  final LatLng? point;
  final LocationProblem? problem;
}

/// Dónde está el teléfono. Las pruebas usan una versión falsa.
abstract interface class LocationService {
  Future<LocationResult> current();

  /// Abre los ajustes de la app, para un permiso bloqueado.
  Future<void> openSettings();
}

class DeviceLocationService implements LocationService {
  /// Una posición guardada por el teléfono sirve de inmediato si es así de
  /// reciente: no hay que esperar una lectura nueva (reporte local 7A2,
  /// "Mi ubicación" tardaba de 10 a 20 segundos).
  static const _freshEnough = Duration(minutes: 2);

  /// Si no llega una lectura nueva, sirve una guardada así de reciente.
  static const _lastKnownMaxAge = Duration(minutes: 10);

  @override
  Future<LocationResult> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationProblem.serviceOff);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(LocationProblem.deniedForever);
      }
      if (permission == LocationPermission.denied) {
        return const LocationResult.failed(LocationProblem.denied);
      }
      final position = await _currentPosition();
      if (position != null) {
        return LocationResult.found(
          LatLng(position.latitude, position.longitude),
        );
      }
      return const LocationResult.failed(LocationProblem.unavailable);
      // Object y no solo Exception: en el navegador algunas funciones del GPS
      // no existen y lanzan UnsupportedError, que no es una Exception. Sin
      // esto, "Cerca de mí" se quedaba cargando para siempre (parte 8G).
    } on Object {
      return const LocationResult.failed(LocationProblem.unavailable);
    }
  }

  Future<Position?> _currentPosition() async {
    // En Android se usa el servicio de ubicación del sistema, no el de
    // Google: así no aparece el aviso "Location Accuracy" de Google, que
    // comparte datos con Google y, si se rechaza, dejaba "Cerca de mí" sin
    // respuesta (reporte local de la etapa 3). Para buscar hostales a unas
    // cuadras basta la precisión media.
    final settings = defaultTargetPlatform == TargetPlatform.android
        ? AndroidSettings(
            accuracy: LocationAccuracy.medium,
            forceLocationManager: true,
            timeLimit: const Duration(seconds: 12),
          )
        : const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 12),
          );
    final recent = await _lastKnown(_freshEnough);
    if (recent != null) return recent;
    try {
      return await Geolocator.getCurrentPosition(locationSettings: settings);
    } on Object {
      // Sin posición nueva a tiempo: la última conocida, si es reciente.
      return _lastKnown(_lastKnownMaxAge);
    }
  }

  Future<Position?> _lastKnown(Duration maxAge) async {
    try {
      final last = await Geolocator.getLastKnownPosition(
        forceAndroidLocationManager: true,
      );
      if (last != null && DateTime.now().difference(last.timestamp) < maxAge) {
        return last;
      }
    } on Object {
      // Sin posición guardada (o el navegador no la ofrece): se pide una nueva.
    }
    return null;
  }

  @override
  Future<void> openSettings() async {
    await Geolocator.openAppSettings();
  }
}
