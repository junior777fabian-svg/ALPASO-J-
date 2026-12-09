import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/adaptive_list_tile.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/design/widgets/rating_stars.dart';
import 'package:alpaso/design/widgets/sized_network_image.dart';
import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/data/location_service.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/notifications/presentation/notification_bell.dart';
import 'package:alpaso/features/explore/presentation/explore_map.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C2. Hostales con cuarto libre para la duración y la llegada elegidas. Abre
/// en el mapa de la zona donde está el teléfono (parte 8G), con la lista en un
/// panel deslizable; también hay vista de solo lista. Se puede usar sin
/// cuenta.
class ExploreScreen extends ConsumerStatefulWidget {
  const ExploreScreen({super.key});

  @override
  ConsumerState<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends ConsumerState<ExploreScreen> {
  bool _showMap = true;
  bool _locating = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Al volver a la app después de un rato, la búsqueda se repite.
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(searchResultsProvider),
    );
    // Al abrir la app, una sola vez: el mapa va a donde está el teléfono.
    // La primera vez Android o iPhone piden permiso.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || ref.read(autoLocateProvider).tried) return;
      if (ref.read(exploreRepositoryProvider) == null) return;
      _locate(silent: true);
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  SearchQueryNotifier get _query => ref.read(searchQueryProvider.notifier);

  Future<void> _useMyLocation() => _locate(silent: false);

  /// Busca la ubicación del teléfono. [silent]: al abrir la app no se muestra
  /// un aviso si falla; el mapa ofrece activarla.
  Future<void> _locate({required bool silent}) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _locating = true);
    final service = ref.read(locationServiceProvider);
    final result = await service.current();
    if (!mounted) return;
    setState(() => _locating = false);
    final point = result.point;
    ref.read(autoLocateProvider.notifier).done(result.problem);
    if (point == null) {
      if (silent) return;
      final problem = result.problem!;
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            duration: const Duration(seconds: 6),
            // Con botón, el aviso no se iría solo y taparía otros botones
            // (reporte local 7A2).
            persist: false,
            content: Text(locationProblemMessage(l10n, problem)),
            action: problem == LocationProblem.deniedForever
                ? SnackBarAction(
                    label: l10n.exploreOpenSettings,
                    onPressed: service.openSettings,
                  )
                : null,
          ),
        );
      return;
    }
    ref.read(userLocationProvider.notifier).set(point);
    _query.update(
      (q) => q.copyWith(center: point, nearMe: true, districtId: () => null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasServer = ref.watch(exploreRepositoryProvider) != null;

    if (!hasServer) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.exploreTitle)),
        body: EmptyState(
          icon: Icons.map_outlined,
          title: l10n.exploreEmptyTitle,
          body: l10n.exploreNoServerBody,
        ),
      );
    }

    final query = ref.watch(searchQueryProvider);
    final results = ref.watch(searchResultsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.exploreTitle),
        actions: [
          const NotificationBell(),
          // En el mapa, "Cerca de mí" es el botón redondo sobre el mapa.
          if (!_showMap)
            IconButton(
              tooltip: l10n.exploreNearMe,
              icon: _locating
                  ? const SizedBox.square(
                      dimension: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      query.nearMe
                          ? Icons.my_location
                          : Icons.location_searching,
                    ),
              onPressed: _locating ? null : _useMyLocation,
            ),
          IconButton(
            tooltip: _showMap ? l10n.exploreShowList : l10n.exploreShowMap,
            icon: Icon(
              _showMap ? Icons.view_list_outlined : Icons.map_outlined,
            ),
            onPressed: () => setState(() => _showMap = !_showMap),
          ),
        ],
      ),
      body: Column(
        children: [
          const _SearchBar(),
          Expanded(
            child: _showMap
                ? ExploreMap(
                    results: results,
                    locating: _locating,
                    onLocate: _useMyLocation,
                  )
                : switch (results) {
                    AsyncData(value: final List<LodgingResult> list)
                        when list.isEmpty =>
                      _PullToRefresh(
                        child: EmptyState(
                          icon: Icons.search_off,
                          title: l10n.exploreNoResultsTitle,
                          body: l10n.exploreNoResultsBody,
                        ),
                      ),
                    AsyncData(value: final List<LodgingResult> list) =>
                      _ResultsList(results: list),
                    AsyncError(:final error) => AppErrorView(
                      error: error,
                      title: l10n.exploreErrorTitle,
                      message: exploreFailureMessage(l10n, error),
                      onRetry: () => ref.invalidate(searchResultsProvider),
                    ),
                    _ => const SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: AppSpacing.md),
                      child: SkeletonList(),
                    ),
                  },
          ),
        ],
      ),
    );
  }
}

/// Deslizar hacia abajo repite la búsqueda, también cuando no hubo
/// resultados.
class _PullToRefresh extends ConsumerWidget {
  const _PullToRefresh({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.refresh(searchResultsProvider.future),
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(height: constraints.maxHeight, child: child),
        ),
      ),
    );
  }
}

/// Llegada y filtros en una fila; con letra grande, uno debajo del otro
/// para que "Llegada: Ahora" se lea completo (reporte local 7A-7B).
class _ArrivalAndFilters extends StatelessWidget {
  const _ArrivalAndFilters({required this.arrival, required this.filters});

  final Widget arrival;
  final Widget filters;

  @override
  Widget build(BuildContext context) {
    final large =
        MediaQuery.textScalerOf(context).scale(10) / 10 >=
        AdaptiveListTile.stackedTextScale;
    if (large) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          arrival,
          const SizedBox(height: AppSpacing.sm),
          filters,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: arrival),
        const SizedBox(width: AppSpacing.sm),
        filters,
      ],
    );
  }
}

/// Duración, llegada y filtros.
class _SearchBar extends ConsumerWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final query = ref.watch(searchQueryProvider);
    final notifier = ref.read(searchQueryProvider.notifier);
    final blocks =
        ref.watch(searchBlocksProvider).value ?? const [4, 6, 8, 12, 24];
    final now = ref.read(clockProvider)();

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        AppSpacing.sm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final h in blocks)
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(l10n.hoursShort(h)),
                      selected: query.blockHours == h,
                      onSelected: (_) =>
                          notifier.update((q) => q.copyWith(blockHours: h)),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          _ArrivalAndFilters(
            arrival: OutlinedButton.icon(
              key: const Key('explore-arrival'),
              icon: const Icon(Icons.schedule),
              label: Text(
                l10n.arrivalLabel(formatArrival(l10n, query.arrival, now)),
                overflow: TextOverflow.ellipsis,
                maxLines: 2,
              ),
              onPressed: () => _pickArrival(context, ref),
            ),
            filters: OutlinedButton.icon(
              key: const Key('explore-filters'),
              // El tema pide botones de ancho completo; en una fila no se
              // puede.
              style: OutlinedButton.styleFrom(minimumSize: const Size(0, 52)),
              icon: const Icon(Icons.tune),
              label: Text(
                query.activeFilters == 0
                    ? l10n.filtersAction
                    : l10n.filtersActive(query.activeFilters),
              ),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                builder: (_) => const _FiltersSheet(),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickArrival(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(searchQueryProvider.notifier);
    final now = ref.read(clockProvider)();
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.bolt),
              title: Text(l10n.arrivalNow),
              onTap: () => Navigator.of(context).pop('now'),
            ),
            ListTile(
              leading: const Icon(Icons.today),
              title: Text(l10n.arrivalLaterToday),
              onTap: () => Navigator.of(context).pop('today'),
            ),
            ListTile(
              leading: const Icon(Icons.event),
              title: Text(l10n.arrivalOtherDay),
              onTap: () => Navigator.of(context).pop('other'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == 'now') {
      notifier.update((q) => q.copyWith(arrival: () => null));
      return;
    }
    var day = DateTime(now.year, now.month, now.day);
    if (choice == 'other') {
      final picked = await showDatePicker(
        context: context,
        initialDate: day.add(const Duration(days: 1)),
        firstDate: day,
        lastDate: day.add(const Duration(days: 7)),
      );
      if (picked == null || !context.mounted) return;
      day = picked;
    }
    final soon = now.add(const Duration(minutes: 30));
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: soon.hour,
        minute: soon.minute < 30 ? 30 : 0,
      ),
    );
    if (time == null || !context.mounted) return;
    var arrival = DateTime(
      day.year,
      day.month,
      day.day,
      time.hour,
      time.minute,
    );
    // Una hora que ya pasó hoy se toma como "ahora".
    if (arrival.isBefore(now)) arrival = now;
    final limit = now.add(const Duration(days: 7));
    if (arrival.isAfter(limit)) arrival = limit;
    notifier.update((q) => q.copyWith(arrival: () => arrival));
  }
}

class _FiltersSheet extends ConsumerStatefulWidget {
  const _FiltersSheet();

  @override
  ConsumerState<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends ConsumerState<_FiltersSheet> {
  late SearchQuery _draft = ref.read(searchQueryProvider);
  late final _maxPrice = TextEditingController(
    text: _draft.maxPriceCents == null
        ? ''
        : centsToInput(_draft.maxPriceCents!),
  );

  @override
  void dispose() {
    _maxPrice.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final districts = ref.watch(districtsProvider).value ?? const <District>[];

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.lg,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.filtersTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.md),
            DropdownButtonFormField<int?>(
              key: const Key('filter-district'),
              initialValue: _draft.districtId,
              isExpanded: true,
              decoration: InputDecoration(labelText: l10n.lodgingDistrictLabel),
              items: [
                DropdownMenuItem(value: null, child: Text(l10n.filterNearby)),
                for (final d in districts)
                  DropdownMenuItem(value: d.id, child: Text(d.name)),
              ],
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(districtId: () => v)),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              key: const Key('filter-max-price'),
              controller: _maxPrice,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: l10n.filterMaxPrice,
                prefixText: 'S/ ',
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.roomTypeJacuzzi),
              value: _draft.needsJacuzzi,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(needsJacuzzi: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.lodgingParkingLabel),
              value: _draft.needsParking,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(needsParking: v)),
            ),
            SwitchListTile(
              key: const Key('filter-wifi'),
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.lodgingWifiLabel),
              value: _draft.needsWifi,
              onChanged: (v) =>
                  setState(() => _draft = _draft.copyWith(needsWifi: v)),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      ref
                          .read(searchQueryProvider.notifier)
                          .update(
                            (q) => q.copyWith(
                              districtId: () => null,
                              maxPriceCents: () => null,
                              needsJacuzzi: false,
                              needsParking: false,
                              needsWifi: false,
                            ),
                          );
                      Navigator.of(context).pop();
                    },
                    child: Text(l10n.filtersClear),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: FilledButton(
                    key: const Key('filters-apply'),
                    onPressed: () {
                      final price = parseSolesToCents(_maxPrice.text);
                      ref
                          .read(searchQueryProvider.notifier)
                          .update(
                            (_) => _draft.copyWith(maxPriceCents: () => price),
                          );
                      Navigator.of(context).pop();
                    },
                    child: Text(l10n.filtersApply),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ResultsList extends ConsumerWidget {
  const _ResultsList({required this.results});

  final List<LodgingResult> results;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      onRefresh: () => ref.refresh(searchResultsProvider.future),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        itemCount: results.length,
        itemBuilder: (context, i) => Entrance(
          key: ValueKey(results[i].lodgingId),
          index: i,
          child: LodgingResultCard(result: results[i]),
        ),
      ),
    );
  }
}

/// Tarjeta de un hostal en la lista de resultados.
class LodgingResultCard extends ConsumerWidget {
  const LodgingResultCard({required this.result, super.key});

  final LodgingResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final hours = ref.watch(searchQueryProvider).blockHours;
    final query = ref.watch(searchQueryProvider);

    final photo = SizedBox.square(
      dimension: 92,
      child: result.coverPhotoUrl == null
          ? const _PhotoPlaceholder()
          : Image.network(
              result.coverPhotoUrl!,
              fit: BoxFit.cover,
              cacheWidth: decodeWidth(context, 92),
              errorBuilder: (context, error, stack) =>
                  const _PhotoPlaceholder(),
            ),
    );
    final amenities = [
      if (result.hasJacuzzi) (Icons.hot_tub_outlined, l10n.roomTypeJacuzzi),
      if (result.hasParking)
        (Icons.local_parking_outlined, l10n.lodgingParkingLabel),
      if (result.hasWifi) (Icons.wifi, l10n.lodgingWifiLabel),
    ];

    return Pressable(
      child: Card(
        key: Key('result-${result.lodgingId}'),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.publicLodging(result.lodgingId)),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.sm + 2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                  child: photo,
                ),
                const SizedBox(width: AppSpacing.md - 2),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        result.name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontSize: 18,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        // Sin la ubicación del cliente, la distancia sería
                        // desde el centro de Lima: no le dice nada.
                        query.nearMe && query.districtId == null
                            ? '${result.districtName} · ${formatDistance(result.distanceMeters)}'
                            : result.districtName,
                        style: theme.textTheme.bodySmall,
                      ),
                      if (result.ratingAvg case final double average) ...[
                        const SizedBox(height: 2),
                        RatingBadge(
                          average: average,
                          count: result.ratingCount,
                          size: 13,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        l10n.priceFrom(
                          formatSoles(result.minPriceCents),
                          hours,
                        ),
                        style: AppTheme.price(context, size: 16),
                      ),
                      if (amenities.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            for (final (icon, label) in amenities)
                              _AmenityTag(icon: icon, label: label),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Un servicio del hostal en una etiqueta chica.
class _AmenityTag extends StatelessWidget {
  const _AmenityTag({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.charcoalMid,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.primary),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sin foto: la cama de la marca sobre un fondo un escalón más claro.
class _PhotoPlaceholder extends StatelessWidget {
  const _PhotoPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.charcoalMid, Color(0xFF1E1B14)],
        ),
      ),
      child: Center(child: BrandMark(size: 46, animate: false)),
    );
  }
}
