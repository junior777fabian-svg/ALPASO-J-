import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/adaptive_list_tile.dart';
import 'package:alpaso/design/widgets/rating_stars.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/features/lodging/presentation/lodging_reviews.dart';
import 'package:alpaso/features/lodging/presentation/photo_gallery.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C3. Ficha del hostal: fotos, servicios, dirección y tipos de cuarto con
/// su precio para la búsqueda actual.
class PublicLodgingScreen extends ConsumerWidget {
  const PublicLodgingScreen({required this.lodgingId, super.key});

  final String lodgingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final lodging = ref.watch(publicLodgingProvider(lodgingId));

    return Scaffold(
      appBar: AppBar(title: Text(lodging.value?.name ?? '')),
      body: switch (lodging) {
        AsyncData(:final value) => _Body(lodging: value),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.exploreErrorTitle,
          message: exploreFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(publicLodgingProvider(lodgingId)),
        ),
        _ => const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonList(count: 3),
        ),
      },
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.lodging});

  final PublicLodging lodging;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final query = ref.watch(searchQueryProvider);
    final offer = ref.watch(lodgingOfferProvider(lodging.id));
    final now = ref.read(clockProvider)();

    return ListView(
      children: [
        PhotoGallery(urls: lodging.photoUrls),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (lodging.pause.isActive(now)) ...[
                Card(
                  key: const Key('lodging-paused-banner'),
                  color: theme.colorScheme.secondaryContainer,
                  child: ListTile(
                    leading: const Icon(Icons.pause_circle_outline),
                    title: Text(l10n.lodgingPausedBanner),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              Entrance(
                child: Text(lodging.name, style: theme.textTheme.headlineLarge),
              ),
              if (lodging.ratingAvg case final double average) ...[
                const SizedBox(height: AppSpacing.xs),
                RatingBadge(average: average, count: lodging.ratingCount),
              ],
              const SizedBox(height: AppSpacing.sm),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Icon(
                      Icons.place_outlined,
                      size: 18,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${lodging.address} · ${lodging.districtName}'),
                        if (lodging.addressReference.isNotEmpty)
                          Text(
                            lodging.addressReference,
                            style: theme.textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  if (lodging.hasParking)
                    Chip(
                      avatar: const Icon(Icons.local_parking, size: 18),
                      label: Text(l10n.lodgingParkingLabel),
                    ),
                  if (lodging.hasWifi)
                    Chip(
                      avatar: const Icon(Icons.wifi, size: 18),
                      label: Text(l10n.lodgingWifiLabel),
                    ),
                ],
              ),
              if (lodging.description.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.sm),
                Text(lodging.description),
              ],
              if (lodging.houseRules.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.md),
                Card(
                  key: const Key('house-rules'),
                  child: ListTile(
                    leading: const Icon(Icons.rule_outlined),
                    title: Text(l10n.lodgingRulesLabel),
                    subtitle: Text(lodging.houseRules),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xl),
              Text(l10n.offerTitle, style: theme.textTheme.headlineSmall),
              Text(
                l10n.offerFor(
                  query.blockHours,
                  formatArrival(l10n, query.arrival, now),
                ),
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              switch (offer) {
                AsyncData(value: final List<OfferRoomType> types) => Column(
                  children: [
                    for (final (i, type) in types.indexed)
                      Entrance(
                        index: i,
                        child: Card(
                          key: Key('offer-${type.roomTypeId}'),
                          child: AdaptiveListTile(
                            title: Text(type.name),
                            subtitle: Text(
                              [
                                l10n.roomGuests(type.maxGuests),
                                if (type.hasJacuzzi) l10n.roomTypeJacuzzi,
                                if (type.hasTv) l10n.roomTypeTv,
                                if (type.hasAirConditioning)
                                  l10n.roomTypeAirConditioning,
                              ].join(' · '),
                            ),
                            trailing: Text(
                              type.priceCents == null
                                  ? l10n.offerNotSold(query.blockHours)
                                  : type.isAvailable
                                  ? formatSoles(type.priceCents!)
                                  : l10n.offerTaken,
                              style: AppTheme.price(context, size: 17).copyWith(
                                color: type.isBookable
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                            onTap: () => context.push(
                              AppRoutes.publicRoomType(
                                lodging.id,
                                type.roomTypeId,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                AsyncError(:final error) => Text(
                  exploreFailureMessage(l10n, error),
                ),
                _ => const SkeletonList(count: 2),
              },
              // Parte 9G: lo que dicen quienes se quedaron.
              if (lodging.ratingAvg != null) ...[
                const SizedBox(height: AppSpacing.xl),
                LodgingReviewsSection(
                  lodgingId: lodging.id,
                  average: lodging.ratingAvg,
                  count: lodging.ratingCount,
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
