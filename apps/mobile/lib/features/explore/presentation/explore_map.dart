import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/design/widgets/dark_map.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/features/explore/presentation/explore_screen.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

/// Explorar con el mapa primero (parte 8G), como las apps de taxi: el mapa
/// de la zona donde está el teléfono, con un punto azul y los hostales con
/// cuarto libre marcados con su precio. Abajo, un panel deslizable con la
/// lista. Al mover el mapa se puede buscar en esa zona.
class ExploreMap extends ConsumerStatefulWidget {
  const ExploreMap({
    required this.results,
    required this.locating,
    required this.onLocate,
    super.key,
  });

  final AsyncValue<List<LodgingResult>> results;
  final bool locating;
  final VoidCallback onLocate;

  /// Mover el mapa más que esto ofrece "Buscar en esta zona".
  static const searchAgainMeters = 400.0;

  @override
  ConsumerState<ExploreMap> createState() => _ExploreMapState();
}

class _ExploreMapState extends ConsumerState<ExploreMap> {
  final _map = MapController();
  bool _ready = false;
  LatLng? _movedTo;
  LodgingResult? _selected;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(ExploreMap old) {
    super.didUpdateWidget(old);
    final now = widget.results.value;
    if (now != null && now != old.results.value) _frameResults(now);
  }

  /// Parte del mapa que tapa el panel de la lista al abrirse.
  static const _sheetShare = 0.42;

  /// Encuadra [points] en la parte visible del mapa, arriba del panel.
  void _focus(List<LatLng> points) {
    if (!_ready || points.isEmpty) return;
    // Se mide el mapa recién dibujado: durante la construcción no se puede.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fit(points);
    });
  }

  void _fit(List<LatLng> points) {
    final height = context.size?.height ?? 600;
    _map.fitCamera(
      CameraFit.coordinates(
        coordinates: points,
        // Arriba: el aviso de ubicación más el alto del pin, que se dibuja
        // por encima de su punto. En un teléfono chico se achica para que
        // quede mapa libre entre el aviso y el panel.
        padding: EdgeInsets.fromLTRB(
          48,
          math.min(136, height * 0.25),
          48,
          height * _sheetShare + 24,
        ),
        maxZoom: 15,
      ),
    );
  }

  /// Cuántos hostales cercanos entran en el encuadre junto a tu ubicación.
  static const _nearestFramed = 3;

  /// Con la ubicación del teléfono, el mapa muestra dónde estás y los
  /// hostales más cercanos, para que el panel y el mapa digan lo mismo. Sin
  /// ella, todos los hostales encontrados.
  void _frameResults(List<LodgingResult> list) {
    final query = ref.read(searchQueryProvider);
    if (!query.nearMe) {
      _focus([for (final r in list) r.location]);
      return;
    }
    final nearest = [...list]
      ..sort((a, b) => a.distanceMeters.compareTo(b.distanceMeters));
    _focus([
      query.center,
      for (final r in nearest.take(_nearestFramed)) r.location,
    ]);
  }

  void _searchHere() {
    final center = _movedTo;
    if (center == null) return;
    setState(() {
      _movedTo = null;
      _selected = null;
    });
    ref
        .read(searchQueryProvider.notifier)
        .update(
          (q) =>
              q.copyWith(center: center, nearMe: true, districtId: () => null),
        );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = ref.watch(searchQueryProvider);
    final me = ref.watch(userLocationProvider);
    final auto = ref.watch(autoLocateProvider);
    final tiles = ref.watch(mapTilesEnabledProvider);
    final list = widget.results.value ?? const <LodgingResult>[];

    // Cuando cambia el centro de la búsqueda (tu ubicación, "Buscar en esta
    // zona"), el mapa va ahí.
    ref.listen(searchQueryProvider, (previous, next) {
      if (previous?.center != next.center) _focus([next.center]);
    });

    final hasMessage = switch (widget.results) {
      AsyncData(value: final items) => items.isEmpty,
      AsyncError() => true,
      _ => false,
    };

    return Stack(
      children: [
        Semantics(
          label: l10n.exploreMapSemantics,
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              backgroundColor: mapBackground,
              initialCenter: query.nearMe || list.isEmpty
                  ? query.center
                  : list.first.location,
              initialZoom: 13,
              minZoom: 10,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: () {
                _ready = true;
                // Tu ubicación y los hostales, arriba del panel.
                _frameResults(list);
              },
              onTap: (_, _) => setState(() => _selected = null),
              onPositionChanged: (camera, hasGesture) {
                if (!hasGesture) return;
                final moved = const Distance().as(
                  LengthUnit.Meter,
                  camera.center,
                  ref.read(searchQueryProvider).center,
                );
                final next = moved > ExploreMap.searchAgainMeters
                    ? camera.center
                    : null;
                if ((next == null) != (_movedTo == null)) {
                  setState(() => _movedTo = next);
                } else {
                  _movedTo = next;
                }
              },
            ),
            children: [
              if (tiles) const DarkTileLayer(),
              if (me != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: me,
                      width: 64,
                      height: 64,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          const _LocationPulse(),
                          SizedBox.square(
                            dimension: 24,
                            child: Semantics(
                              key: const Key('my-location-dot'),
                              label: l10n.exploreYouAreHere,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFF2F80ED),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.white,
                                    width: 3,
                                  ),
                                  boxShadow: const [
                                    BoxShadow(
                                      color: Colors.black45,
                                      blurRadius: 6,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  for (final r in list)
                    Marker(
                      point: r.location,
                      width: 96,
                      height: LodgingPin.height,
                      // La punta del ícono queda sobre el hostal.
                      alignment: Alignment.topCenter,
                      child: GestureDetector(
                        key: Key('pin-${r.lodgingId}'),
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _selected = r),
                        child: LodgingPin(
                          price: formatSoles(r.minPriceCents),
                          selected: _selected == r,
                        ),
                      ),
                    ),
                ],
              ),
              if (tiles) const DarkMapAttribution(),
            ],
          ),
        ),

        // Arriba: buscar en la zona que se está mirando, o activar la
        // ubicación si no se pudo obtener.
        Positioned(
          top: AppSpacing.sm,
          left: AppSpacing.md,
          right: 72,
          child: Align(
            alignment: Alignment.topLeft,
            child: _movedTo != null
                ? FilledButton.tonalIcon(
                    key: const Key('search-this-area'),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                    ),
                    onPressed: _searchHere,
                    icon: const Icon(Icons.search),
                    label: Text(l10n.exploreSearchThisArea),
                  )
                : (auto.tried && me == null)
                ? ActionChip(
                    key: const Key('location-off-chip'),
                    avatar: const Icon(Icons.location_off_outlined, size: 18),
                    label: Text(l10n.exploreLocationChip),
                    onPressed: widget.locating ? null : widget.onLocate,
                  )
                : const SizedBox.shrink(),
          ),
        ),

        // Volver a mi ubicación.
        Positioned(
          top: AppSpacing.sm,
          right: AppSpacing.md,
          child: FloatingActionButton.small(
            key: const Key('map-near-me'),
            heroTag: null,
            tooltip: l10n.exploreNearMe,
            onPressed: widget.locating ? null : widget.onLocate,
            child: widget.locating
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  )
                : Icon(
                    me != null ? Icons.my_location : Icons.location_searching,
                  ),
          ),
        ),

        // Abajo: el hostal elegido en el mapa, o la lista deslizable.
        if (_selected != null)
          Positioned(
            left: AppSpacing.md,
            right: AppSpacing.md,
            bottom: AppSpacing.md,
            child: Entrance(
              key: ValueKey(_selected!.lodgingId),
              child: LodgingResultCard(result: _selected!),
            ),
          )
        else
          DraggableScrollableSheet(
            // Con un aviso (sin resultados o error) se abre más alto, para
            // que se lea completo con su botón.
            key: Key(hasMessage ? 'results-sheet-message' : 'results-sheet'),
            initialChildSize: hasMessage ? 0.75 : _sheetShare,
            minChildSize: 0.16,
            maxChildSize: 0.92,
            builder: (context, scroll) => Material(
              // Un tono más claro que el mapa oscuro, para que se distinga.
              color: const Color(0xFF151515),
              elevation: 8,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListView(
                controller: scroll,
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                children: [
                  Center(
                    child: Container(
                      width: 44,
                      height: 5,
                      margin: const EdgeInsets.only(
                        top: AppSpacing.xs,
                        bottom: AppSpacing.md,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.goldGradient,
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                  ...switch (widget.results) {
                    AsyncData(value: final items) when items.isEmpty => [
                      EmptyState(
                        compact: true,
                        icon: Icons.search_off,
                        title: l10n.exploreNoResultsTitle,
                        body: l10n.exploreNoResultsMapBody,
                      ),
                    ],
                    AsyncData(value: final items) => [
                      SwapText(
                        query.nearMe
                            ? l10n.exploreNearbyCount(items.length)
                            : l10n.exploreResultsCount(items.length),
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      for (final (i, r) in items.indexed)
                        Entrance(
                          key: ValueKey(r.lodgingId),
                          index: i,
                          child: LodgingResultCard(result: r),
                        ),
                    ],
                    AsyncError(:final error) => [
                      EmptyState(
                        compact: true,
                        icon: Icons.error_outline,
                        title: l10n.exploreErrorTitle,
                        body: exploreFailureMessage(l10n, error),
                        action: FilledButton(
                          onPressed: () =>
                              ref.invalidate(searchResultsProvider),
                          child: Text(l10n.profileRetryAction),
                        ),
                      ),
                    ],
                    _ => [const SkeletonList(count: 2)],
                  },
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Ícono de un hostal en el mapa (pedido del dueño): una cama en un círculo
/// dorado con su precio debajo, como los autos en las apps de taxi. El
/// elegido se ve en perla.
class LodgingPin extends StatelessWidget {
  const LodgingPin({required this.price, this.selected = false, super.key});

  /// Alto total: ícono, precio y la punta.
  static const double height = 72;

  final String price;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final fill = selected ? AppColors.pearl : theme.colorScheme.primary;
    // Las etiquetas del mapa no crecen con la letra del sistema (como en las
    // apps de mapas): taparían el mapa. El precio está también en la lista.
    final pin = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: fill,
              gradient: selected
                  ? null
                  : const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.goldGradient,
                    ),
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.charcoal, width: 2),
              boxShadow: [
                const BoxShadow(color: Colors.black54, blurRadius: 6),
                // Un halo del color del pin, como una luz en la noche.
                BoxShadow(
                  color: fill.withValues(alpha: 0.35),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: const Icon(Icons.bed, color: AppColors.charcoal, size: 22),
          ),
          // La punta, que señala el lugar exacto.
          CustomPaint(size: const Size(12, 6), painter: _PinTip(fill)),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: AppColors.charcoal.withValues(alpha: 0.9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: fill),
            ),
            child: Text(
              price,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: AppTheme.displayFont,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: fill,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (reduceMotion(context)) return pin;
    // Al aparecer, el pin cae y rebota; el elegido crece un poco.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: AppTheme.slow,
      curve: AppTheme.spring,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, -14 * (1 - t)),
          child: child,
        ),
      ),
      child: AnimatedScale(
        scale: selected ? 1.14 : 1,
        duration: AppTheme.medium,
        curve: AppTheme.spring,
        alignment: Alignment.topCenter,
        child: pin,
      ),
    );
  }
}

/// Ondas que salen del punto azul al encontrarte. Se repite tres veces y se
/// detiene: un mapa que se mueve siempre cansa y gasta batería.
class _LocationPulse extends StatefulWidget {
  const _LocationPulse();

  @override
  State<_LocationPulse> createState() => _LocationPulseState();
}

class _LocationPulseState extends State<_LocationPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started && !reduceMotion(context)) {
      _started = true;
      _controller.repeat(count: 3);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeOut.transform(_controller.value);
          final done = !_controller.isAnimating;
          return Container(
            width: done ? 40 : 24 + 40 * t,
            height: done ? 40 : 24 + 40 * t,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFF2F80ED)
                  .withValues(alpha: done ? 0.18 : 0.35 * (1 - t)),
            ),
          );
        },
      ),
    );
  }
}

class _PinTip extends CustomPainter {
  const _PinTip(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final path = ui.Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_PinTip old) => old.color != color;
}
