import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/my_bookings/presentation/booking_status_pill.dart';
import 'package:alpaso/design/widgets/ticket_card.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/notifications/presentation/notification_bell.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C6. Reservas activas arriba, historial abajo.
class MyBookingsScreen extends ConsumerWidget {
  const MyBookingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(authUserProvider).value;
    final hasServer = ref.watch(bookingRepositoryProvider) != null;
    final bookings = ref.watch(myBookingsProvider);
    final now = ref.read(clockProvider)();
    final theme = Theme.of(context);

    Widget body;
    if (!hasServer || user == null) {
      body = EmptyState(
        icon: Icons.confirmation_number_outlined,
        title: l10n.bookingsEmptyTitle,
        body: hasServer ? l10n.bookingsSignInBody : l10n.bookingsEmptyBody,
        action: hasServer
            ? FilledButton(
                onPressed: () => context.push(AppRoutes.signIn),
                child: Text(l10n.profileSignInAction),
              )
            : null,
      );
    } else {
      body = switch (bookings) {
        AsyncData(value: final List<Booking> list) when list.isEmpty =>
          EmptyState(
            icon: Icons.confirmation_number_outlined,
            title: l10n.bookingsEmptyTitle,
            body: l10n.bookingsEmptyBody,
          ),
        AsyncData(value: final List<Booking> list) => RefreshIndicator(
          onRefresh: () => ref.refresh(myBookingsProvider.future),
          child: ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              for (final (title, items) in [
                (
                  l10n.bookingsActive,
                  list.where((b) => b.status.isActive).toList(),
                ),
                (
                  l10n.bookingsHistory,
                  list.where((b) => !b.status.isActive).toList(),
                ),
              ])
                if (items.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(title, style: theme.textTheme.headlineSmall),
                  ),
                  for (final (i, b) in items.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: AppSpacing.md),
                      child: Entrance(
                        key: ValueKey(b.id),
                        index: i,
                        child: Pressable(
                          child: TicketCard(
                            key: Key('booking-${b.id}'),
                            highlight: b.status == BookingStatus.confirmed,
                            onTap: () =>
                                context.push(AppRoutes.bookingDetail(b.id)),
                            top: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md + 2,
                                AppSpacing.md,
                                AppSpacing.md + 2,
                                0,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  BookingStatusPill(status: b.status),
                                  const SizedBox(height: AppSpacing.sm),
                                  Text(
                                    b.lodgingName,
                                    style: theme.textTheme.titleLarge,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${b.roomTypeName} · ${formatArrival(l10n, b.arrival, now)} · ${b.blockHours} h',
                                    style: theme.textTheme.bodySmall,
                                  ),
                                ],
                              ),
                            ),
                            bottom: Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md + 2,
                                0,
                                AppSpacing.md + 2,
                                AppSpacing.md,
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: AppSpacing.md,
                                runSpacing: AppSpacing.xs,
                                children: [
                                  Text(
                                    formatSoles(b.totalCents),
                                    style: AppTheme.price(
                                      context,
                                      size: 17,
                                    ).copyWith(color: AppColors.pearl),
                                  ),
                                  if (b.status == BookingStatus.confirmed)
                                    Text(
                                      b.code,
                                      style: AppTheme.price(
                                        context,
                                        size: 17,
                                      ).copyWith(letterSpacing: 3),
                                    ),
                                  // Parte 9G: invita a calificar mientras
                                  // se puede.
                                  if (b.canReview(now) && b.review == null)
                                    Row(
                                      key: Key(
                                        'booking-review-pending-${b.id}',
                                      ),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.star_outline_rounded,
                                          size: 18,
                                          color: AppColors.gold,
                                        ),
                                        const SizedBox(width: 4),
                                        Flexible(
                                          child: Text(
                                            l10n.reviewPending,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                                  color: AppColors.gold,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
            ],
          ),
        ),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.profileLoadErrorTitle,
          message: bookingFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(myBookingsProvider),
        ),
        _ => const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonList(),
        ),
      };
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.bookingsTitle),
        actions: const [NotificationBell()],
      ),
      body: body,
    );
  }
}
