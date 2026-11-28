import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/data/location_service.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Centro de Lima, para el primer encuadre.
const limaCenter = LatLng(-12.0464, -77.0428);

/// Mapa con un pin fijo al centro: el dueño mueve el mapa hasta que el pin
/// quede sobre la puerta de su hostal. Con "Mi ubicación" el mapa salta a
/// donde está el teléfono.
class LocationPicker extends ConsumerStatefulWidget {
  const LocationPicker({
    required this.initial,
    required this.onChanged,
    this.target,
    super.key,
  });

  final LatLng initial;
  final ValueChanged<LatLng> onChanged;

  /// Cuando cambia, el mapa se mueve a este punto (por ejemplo, al elegir
  /// un distrito). Quien lo cambia ya debe tener ese punto como ubicación.
  final LatLng? target;

  @override
  ConsumerState<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends ConsumerState<LocationPicker> {
  final _map = MapController();
  bool _ready = false;
  bool _locating = false;

  @override
  void didUpdateWidget(LocationPicker old) {
    super.didUpdateWidget(old);
    final target = widget.target;
    // Quien cambia el destino ya guardó ese punto: aquí solo se mueve el
    // mapa (avisar durante la construcción no está permitido).
    if (target != null && target != old.target && _ready) {
      _map.move(target, 16);
    }
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _moveTo(LatLng point) {
    if (_ready) _map.move(point, 16);
    widget.onChanged(point);
  }

  Future<void> _useMyLocation() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(locationServiceProvider);
    setState(() => _locating = true);
    final result = await service.current();
    if (!mounted) return;
    setState(() => _locating = false);
    final point = result.point;
    if (point != null) {
      _moveTo(point);
      return;
    }
    final problem = result.problem!;
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 6),
          // Con botón, el aviso no se iría solo y taparía otros botones
          // (reporte local 7A2).
          persist: false,
          content: Text(_problemMessage(l10n, problem)),
          action: problem == LocationProblem.deniedForever
              ? SnackBarAction(
                  label: l10n.exploreOpenSettings,
                  onPressed: service.openSettings,
                )
              : null,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final tiles = ref.watch(mapTilesEnabledProvider);
    final scheme = Theme.of(context).colorScheme;

    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        height: 240,
        child: Stack(
          children: [
            Semantics(
              label: l10n.lodgingMapSemantics,
              child: FlutterMap(
                mapController: _map,
                options: MapOptions(
                  initialCenter: widget.initial,
                  initialZoom: 16,
                  minZoom: 10,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                  ),
                  onMapReady: () => _ready = true,
                  onPositionChanged: (camera, hasGesture) {
                    if (hasGesture) widget.onChanged(camera.center);
                  },
                ),
                children: [
                  if (tiles)
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'pe.alpaso.app',
                    ),
                  if (tiles)
                    const SimpleAttributionWidget(
                      source: Text('OpenStreetMap'),
                    ),
                ],
              ),
            ),
            IgnorePointer(
              child: Center(
                child: Padding(
                  // La punta del pin queda en el centro exacto.
                  padding: const EdgeInsets.only(bottom: 40),
                  child: Icon(
                    Icons.location_on,
                    size: 40,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
            Positioned(
              right: 8,
              top: 8,
              child: IconButton.filled(
                key: const Key('map-my-location'),
                tooltip: l10n.lodgingMapMyLocation,
                onPressed: _locating ? null : _useMyLocation,
                icon: _locating
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Por qué no funcionó "Mi ubicación" en el mapa del dueño. Aquí no hay
/// "Filtros": la salida es mover el mapa a mano.
String _problemMessage(AppLocalizations l10n, LocationProblem problem) =>
    switch (problem) {
      LocationProblem.serviceOff => l10n.lodgingMapLocationOff,
      LocationProblem.denied => l10n.lodgingMapLocationDenied,
      LocationProblem.deniedForever => l10n.lodgingMapLocationBlocked,
      LocationProblem.unavailable => l10n.lodgingMapNoLocation,
    };
