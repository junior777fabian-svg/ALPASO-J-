import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/notifications/data/notifications_providers.dart';
import 'package:alpaso/features/notifications/domain/app_notification.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Avisos de la cuenta (parte 8A). Al abrir la pantalla quedan leídos.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    // Se muestran como llegaron (los nuevos resaltados) y en el servidor
    // quedan leídos: la campana vuelve a cero.
    WidgetsBinding.instance.addPostFrameCallback((_) => _markRead());
  }

  Future<void> _markRead() async {
    final repository = ref.read(notificationsRepositoryProvider);
    if (repository == null) return;
    try {
      await repository.markAllRead();
      if (mounted) ref.invalidate(unreadNotificationsProvider);
    } on Exception {
      // Sin conexión: quedan sin leer y se marcan la próxima vez.
    }
  }

  void _open(AppNotification n) {
    // Parte 9G: la respuesta de Ayuda se lee en "Mis consultas".
    if (n.kind == 'support_resolved') {
      context.push(AppRoutes.supportCases);
      return;
    }
    switch (n.audience) {
      case NotificationAudience.customer when n.bookingId != null:
        context.push(AppRoutes.bookingDetail(n.bookingId!));
      case NotificationAudience.host when n.lodgingId != null:
        context.push(AppRoutes.reception(n.lodgingId!));
      case _:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final list = ref.watch(notificationsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.notificationsTitle)),
      body: switch (list) {
        AsyncData(value: final items) when items.isEmpty => EmptyState(
          icon: Icons.notifications_none,
          title: l10n.notificationsEmptyTitle,
          body: l10n.notificationsEmptyBody,
        ),
        AsyncData(value: final items) => RefreshIndicator(
          onRefresh: () => ref.refresh(notificationsProvider.future),
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => Entrance(
              key: ValueKey(items[i].id),
              index: i,
              child: _Tile(
                notification: items[i],
                onTap: () => _open(items[i]),
              ),
            ),
          ),
        ),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.notificationsErrorTitle,
          message: l10n.authErrorUnknown,
          onRetry: () => ref.invalidate(notificationsProvider),
        ),
        _ => const SingleChildScrollView(
          padding: EdgeInsets.all(AppSpacing.md),
          child: SkeletonList(),
        ),
      },
    );
  }
}

class _Tile extends ConsumerWidget {
  const _Tile({required this.notification, required this.onTap});

  final AppNotification notification;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final n = notification;
    final now = ref.read(clockProvider)();
    return ListTile(
      key: Key('notification-${n.id}'),
      onTap: onTap,
      leading: Badge(
        // Un punto dorado en los avisos sin leer.
        isLabelVisible: n.isUnread,
        smallSize: 10,
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color:
                (n.isUnread
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurfaceVariant)
                    .withValues(alpha: 0.12),
          ),
          child: Icon(
            _icon(n.kind),
            color: n.isUnread
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
      title: Text(
        n.title,
        style: theme.textTheme.titleSmall?.copyWith(
          fontSize: 15,
          fontWeight: n.isUnread ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: Text('${n.body}\n${formatWhen(l10n, n.createdAt, now)}'),
      isThreeLine: true,
    );
  }

  static IconData _icon(String kind) => switch (kind) {
    'booking_confirmed' || 'host_new_booking' => Icons.event_available,
    'booking_cancelled' || 'host_booking_cancelled' => Icons.event_busy,
    'booking_reminder' => Icons.alarm,
    'refund' => Icons.payments_outlined,
    'booking_expired' => Icons.timer_off_outlined,
    'booking_extended' || 'host_booking_extended' => Icons.more_time,
    'review_request' => Icons.star_outline_rounded,
    'support_resolved' => Icons.mark_chat_read_outlined,
    _ => Icons.notifications_outlined,
  };
}

/// "Hoy 21:30", "Ayer 09:10" o "5 dic 18:00".
String formatWhen(AppLocalizations l10n, DateTime at, DateTime now) {
  final time = DateFormat('HH:mm', 'es').format(at);
  final days = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(at.year, at.month, at.day)).inDays;
  if (days == 0) return l10n.arrivalToday(time);
  if (days == 1) return l10n.notificationsYesterday(time);
  return '${DateFormat('d MMM', 'es').format(at)} $time';
}
