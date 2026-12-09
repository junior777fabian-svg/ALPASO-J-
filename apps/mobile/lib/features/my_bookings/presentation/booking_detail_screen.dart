import 'dart:async';

import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/my_bookings/presentation/booking_status_pill.dart';
import 'package:alpaso/features/my_bookings/presentation/extend_stay_sheet.dart';
import 'package:alpaso/features/my_bookings/presentation/review_card.dart';
import 'package:alpaso/design/widgets/ticket_card.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/core/links/external_links.dart';
import 'package:alpaso/design/widgets/adaptive_list_tile.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/features/business/domain/booking_pause.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/notifications/data/notifications_providers.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

/// C6. Detalle de una reserva: código y QR para recepción, cómo llegar,
/// tiempo restante y cancelación.
class BookingDetailScreen extends ConsumerStatefulWidget {
  const BookingDetailScreen({required this.bookingId, super.key});

  final String bookingId;

  @override
  ConsumerState<BookingDetailScreen> createState() =>
      _BookingDetailScreenState();
}

class _BookingDetailScreenState extends ConsumerState<BookingDetailScreen> {
  Timer? _ticker;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _cancel(Booking booking) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final now = ref.read(clockProvider)();
    final paid = booking.status == BookingStatus.confirmed;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.cancelTitle),
        content: Text(
          paid && booking.canCancelWithRefund(now)
              ? l10n.cancelRefundBody(formatSoles(booking.totalCents))
              : l10n.cancelUnpaidBody,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancelKeep),
          ),
          FilledButton(
            key: const Key('cancel-confirm'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.cancelAction),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _busy = true);
    try {
      final refund = await ref
          .read(bookingRepositoryProvider)!
          .cancel(booking.id);
      ref
        ..invalidate(bookingProvider(booking.id))
        ..invalidate(myBookingsProvider)
        ..invalidate(searchResultsProvider)
        ..invalidate(unreadNotificationsProvider)
        ..invalidate(notificationsProvider);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            refund > 0
                ? l10n.cancelDoneRefund(formatSoles(refund))
                : l10n.cancelDone,
          ),
        ),
      );
    } on Object catch (error) {
      messenger.showSnackBar(
        SnackBar(content: Text(bookingFailureMessage(l10n, error))),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final booking = ref.watch(bookingProvider(widget.bookingId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookingDetailTitle)),
      body: switch (booking) {
        AsyncData(:final value) => _details(context, l10n, value),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.bookingLoadErrorTitle,
          message: bookingFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(bookingProvider(widget.bookingId)),
        ),
        _ => const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonList(count: 2),
        ),
      },
    );
  }

  Widget _details(BuildContext context, AppLocalizations l10n, Booking b) {
    final theme = Theme.of(context);
    final now = ref.read(clockProvider)();
    final confirmed = b.status == BookingStatus.confirmed;
    final canCancel =
        !b.isOffline &&
        (b.status == BookingStatus.pendingPayment ||
            (confirmed && b.canCancelWithRefund(now)));

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (b.isOffline) ...[
          Card(
            key: const Key('booking-offline'),
            child: ListTile(
              leading: const Icon(Icons.cloud_off_outlined),
              title: Text(l10n.bookingOfflineNotice),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        // La reserva como un pase: el hostal arriba y, tras el troquel, lo
        // que se muestra en recepción.
        Entrance(
          child: TicketCard(
            highlight: confirmed,
            top: GoldGlow(
              strength: confirmed ? 0.14 : 0.06,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookingStatusPill(
                      status: b.status,
                      textKey: const Key('booking-status'),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(b.lodgingName, style: theme.textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      '${b.roomTypeName} · ${b.blockHours} h',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            bottom: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: confirmed
                  ? Column(
                      children: [
                        _QrReveal(
                          child: Container(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusLg,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: AppColors.gold.withValues(alpha: 0.25),
                                  blurRadius: 28,
                                ),
                              ],
                            ),
                            child: QrImageView(
                              data: 'ALPASO:${b.code}',
                              size: 196,
                              semanticsLabel: l10n.bookingQrSemantics,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        _CodeText(code: b.code),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          l10n.bookingCodeHelp,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    )
                  // Con letra grande el monto baja a la línea siguiente.
                  : Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.sm,
                      children: [
                        Text(
                          l10n.bookingTotal,
                          style: theme.textTheme.titleSmall,
                        ),
                        Text(
                          formatSoles(b.totalCents),
                          style: AppTheme.price(context, size: 20),
                        ),
                      ],
                    ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Entrance(
          index: 1,
          child: Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.schedule),
                  title: Text(
                    l10n.bookingArrival(formatArrival(l10n, b.arrival, now)),
                  ),
                  subtitle: Text(
                    confirmed && b.arrival.isAfter(now)
                        ? l10n.bookingStartsIn(
                            formatRemaining(b.arrival.difference(now)),
                          )
                        : l10n.bookingDeparture(
                            formatArrival(l10n, b.departure, now),
                          ),
                  ),
                ),
                AdaptiveListTile(
                  leading: const Icon(Icons.place_outlined),
                  title: Text(b.address),
                  trailing: TextButton(
                    onPressed: () => launchUrl(
                      Uri.parse(
                        'https://www.google.com/maps/dir/?api=1&destination='
                        '${b.location.latitude},${b.location.longitude}',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    child: Text(l10n.bookingDirections),
                  ),
                ),
                if (b.receptionPhone case final String phone
                    when b.status == BookingStatus.confirmed ||
                        b.status == BookingStatus.checkedIn)
                  AdaptiveListTile(
                    key: const Key('booking-call-reception'),
                    leading: const Icon(Icons.phone_outlined),
                    title: Text(l10n.bookingCallReception),
                    subtitle: Text(
                      '${displayPhone(phone)} · ${l10n.bookingReceptionHelp}',
                    ),
                    onTap: () => ref.read(linkOpenerProvider)(
                      Uri(scheme: 'tel', path: phone),
                    ),
                    trailing: isMobilePhone(phone)
                        ? TextButton(
                            key: const Key('booking-whatsapp-reception'),
                            onPressed: () => ref.read(linkOpenerProvider)(
                              Uri.parse('https://wa.me/${phone.substring(1)}'),
                            ),
                            child: Text(l10n.bookingWhatsAppReception),
                          )
                        : null,
                  ),
                for (final item in b.items)
                  AdaptiveListTile(
                    dense: true,
                    leading: const Icon(Icons.local_drink_outlined),
                    title: Text('${item.quantity} × ${item.name}'),
                    trailing: Text(formatSoles(item.subtotalCents)),
                  ),
                for (final extension in b.extensions)
                  AdaptiveListTile(
                    leading: const Icon(Icons.more_time),
                    title: Text(
                      l10n.extendPaidLine(
                        extension.fromBlockHours,
                        extension.toBlockHours,
                      ),
                    ),
                    trailing: Text(formatSoles(extension.amountCents)),
                  ),
                AdaptiveListTile(
                  title: Text(l10n.bookingTotal),
                  trailing: Text(
                    formatSoles(b.totalCents),
                    style: AppTheme.price(context, size: 18),
                  ),
                ),
                if (b.refundCents != null)
                  AdaptiveListTile(
                    title: Text(l10n.bookingRefunded),
                    trailing: Text(formatSoles(b.refundCents!)),
                  ),
              ],
            ),
          ),
        ),
        // Parte 9G: al terminar, calificar la estadía.
        if (b.status == BookingStatus.completed &&
            (b.canReview(now) || b.review != null)) ...[
          const SizedBox(height: AppSpacing.md),
          Entrance(
            index: 2,
            child: ReviewCard(key: ValueKey('review-${b.id}'), booking: b),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Text(l10n.bookingBringId, style: theme.textTheme.bodySmall),
        const SizedBox(height: AppSpacing.md),
        // Parte 9D: durante la estadía se pueden agregar horas.
        if (b.status == BookingStatus.checkedIn &&
            !b.isOffline &&
            b.departure.isAfter(now))
          Pressable(
            child: FilledButton.icon(
              key: const Key('booking-extend'),
              onPressed: () => showExtendStaySheet(context, b.id),
              icon: const Icon(Icons.more_time),
              label: Text(l10n.extendAction),
            ),
          ),
        if (b.status == BookingStatus.pendingPayment)
          FilledButton(
            onPressed: () => context.push(AppRoutes.payment(b.id)),
            child: Text(l10n.bookingPayAction),
          ),
        if (canCancel)
          OutlinedButton(
            key: const Key('booking-cancel'),
            onPressed: _busy ? null : () => _cancel(b),
            child: Text(l10n.cancelAction),
          )
        else if (confirmed)
          Text(l10n.cancelWindowClosedHelp, style: theme.textTheme.bodySmall),
      ],
    );
  }
}

/// El QR aparece creciendo desde el centro, como un sello.
class _QrReveal extends StatelessWidget {
  const _QrReveal({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (reduceMotion(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.85, end: 1),
      duration: AppTheme.slow,
      curve: AppTheme.spring,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: child,
    );
  }
}

/// El código de la reserva: las letras llegan separadas y se juntan.
class _CodeText extends StatelessWidget {
  const _CodeText({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.displaySmall?.copyWith(
      color: AppColors.goldLight,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    // Nodo propio para lectores de pantalla: el código se anuncia solo, no
    // mezclado con el resto del pase.
    Widget text(double spacing) => Semantics(
      container: true,
      child: Text(
        code,
        key: const Key('booking-code'),
        textAlign: TextAlign.center,
        style: style?.copyWith(letterSpacing: spacing),
      ),
    );
    if (reduceMotion(context)) return text(8);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 22, end: 8),
      duration: const Duration(milliseconds: 900),
      curve: AppTheme.easeOut,
      builder: (context, spacing, _) => text(spacing),
    );
  }
}
