import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/business/domain/booking_pause.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:alpaso/features/business/presentation/booking_pause_card.dart';
import 'package:alpaso/features/business/presentation/business_messages.dart';
import 'package:alpaso/features/business/presentation/lodging_status_chip.dart';
import 'package:alpaso/features/business/presentation/offer_sections.dart';
import 'package:alpaso/features/business/presentation/photo_widgets.dart';
import 'package:alpaso/features/lodging/presentation/lodging_reviews.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Ficha del hostal para su dueño: estado de revisión, datos, cuartos y
/// extras, y el envío a revisión.
class LodgingDetailScreen extends ConsumerStatefulWidget {
  const LodgingDetailScreen({required this.lodgingId, super.key});

  final String lodgingId;

  @override
  ConsumerState<LodgingDetailScreen> createState() =>
      _LodgingDetailScreenState();
}

class _LodgingDetailScreenState extends ConsumerState<LodgingDetailScreen> {
  bool _busy = false;

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(businessRepositoryProvider)!
          .submitLodging(widget.lodgingId);
      ref
        ..invalidate(lodgingProvider(widget.lodgingId))
        ..invalidate(myLodgingsProvider);
      messenger.showSnackBar(SnackBar(content: Text(l10n.lodgingSubmitted)));
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(businessFailureMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final lodging = ref.watch(lodgingProvider(widget.lodgingId));

    return Scaffold(
      appBar: AppBar(
        title: Text(lodging.value?.name ?? l10n.businessTitle),
        actions: [
          if (lodging.hasValue)
            IconButton(
              tooltip: l10n.lodgingEditTitle,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () =>
                  context.push(AppRoutes.editLodging(widget.lodgingId)),
            ),
        ],
      ),
      body: switch (lodging) {
        AsyncData(:final value) => RefreshIndicator(
          onRefresh: () =>
              ref.refresh(lodgingProvider(widget.lodgingId).future),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              _StatusCard(lodging: value),
              if (value.status == LodgingStatus.published) ...[
                const SizedBox(height: AppSpacing.sm),
                BookingPauseCard(lodgingId: widget.lodgingId),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: [
                    FilledButton.tonalIcon(
                      key: const Key('open-reception'),
                      onPressed: () =>
                          context.push(AppRoutes.reception(widget.lodgingId)),
                      icon: const Icon(Icons.room_service_outlined),
                      label: Text(l10n.receptionTitle),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => context.push(
                        AppRoutes.hostBookings(widget.lodgingId),
                      ),
                      icon: const Icon(Icons.event_note_outlined),
                      label: Text(l10n.hostBookingsTitle),
                    ),
                    OutlinedButton.icon(
                      key: const Key('open-earnings'),
                      onPressed: () =>
                          context.push(AppRoutes.earnings(widget.lodgingId)),
                      icon: const Icon(Icons.payments_outlined),
                      label: Text(l10n.earningsTitle),
                    ),
                    OutlinedButton.icon(
                      key: const Key('open-staff'),
                      onPressed: () =>
                          context.push(AppRoutes.staff(widget.lodgingId)),
                      icon: const Icon(Icons.group_outlined),
                      label: Text(l10n.staffTitle),
                    ),
                  ],
                ),
                // Parte 9G: lo que dicen los clientes, sin saber quién.
                const SizedBox(height: AppSpacing.md),
                LodgingReviewsSection(
                  lodgingId: widget.lodgingId,
                  average: value.ratingAvg,
                  count: value.ratingCount,
                ),
              ],
              const SizedBox(height: AppSpacing.md),
              _DataCard(lodging: value),
              const SizedBox(height: AppSpacing.md),
              LodgingPhotosSection(lodgingId: widget.lodgingId),
              const SizedBox(height: AppSpacing.md),
              RoomTypesSection(lodgingId: widget.lodgingId),
              const SizedBox(height: AppSpacing.md),
              ProductsSection(lodgingId: widget.lodgingId),
              const SizedBox(height: AppSpacing.lg),
              if (value.status.canSubmit) ...[
                Text(
                  l10n.lodgingSubmitHelp,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  key: const Key('lodging-submit'),
                  onPressed: _busy ? null : _submit,
                  child: Text(l10n.lodgingSubmitAction),
                ),
              ],
            ],
          ),
        ),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.profileLoadErrorTitle,
          message: businessFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(lodgingProvider(widget.lodgingId)),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.lodging});

  final Lodging lodging;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LodgingStatusChip(status: lodging.status),
            const SizedBox(height: AppSpacing.sm),
            Text(lodgingStatusHelp(l10n, lodging.status)),
            if (lodging.status == LodgingStatus.rejected &&
                lodging.reviewNote.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.sm),
              Text(
                l10n.lodgingReviewNote(lodging.reviewNote),
                key: const Key('lodging-review-note'),
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DataCard extends StatelessWidget {
  const _DataCard({required this.lodging});

  final Lodging lodging;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final d = lodging.draft;
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.place_outlined),
            title: Text(d.address),
            subtitle: Text(
              [
                lodging.districtName,
                d.addressReference,
              ].where((s) => s.isNotEmpty).join(' · '),
            ),
          ),
          if (lodging.receptionPhone case final String phone)
            ListTile(
              key: const Key('lodging-reception-phone'),
              leading: const Icon(Icons.phone_outlined),
              title: Text(displayPhone(phone)),
              subtitle: Text(l10n.receptionPhoneLabel),
            ),
          ListTile(
            leading: const Icon(Icons.cleaning_services_outlined),
            title: Text(l10n.lodgingCleaningLabel),
            subtitle: Text(l10n.lodgingMinutes(d.cleaningMinutes)),
          ),
          // Cada servicio con su ícono: con uno solo para todos, el Wifi
          // salía con el de cochera (reporte local de la etapa 2).
          if (d.hasParking)
            ListTile(
              key: const Key('service-parking'),
              leading: const Icon(Icons.local_parking_outlined),
              title: Text(l10n.lodgingParkingLabel),
            ),
          if (d.hasWifi)
            ListTile(
              key: const Key('service-wifi'),
              leading: const Icon(Icons.wifi),
              title: Text(l10n.lodgingWifiLabel),
            ),
        ],
      ),
    );
  }
}
