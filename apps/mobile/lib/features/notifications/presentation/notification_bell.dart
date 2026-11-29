import 'dart:async';

import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/notifications/data/notifications_providers.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Campana de avisos con el número de avisos sin leer. Solo con sesión.
///
/// Mientras la app está abierta revisa cada minuto, y también al volver a
/// la app. (El push, cuando exista, avisará con la app cerrada.)
class NotificationBell extends ConsumerStatefulWidget {
  const NotificationBell({super.key});

  static const refreshEvery = Duration(minutes: 1);

  @override
  ConsumerState<NotificationBell> createState() => _NotificationBellState();
}

class _NotificationBellState extends ConsumerState<NotificationBell> {
  Timer? _timer;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(
      NotificationBell.refreshEvery,
      (_) => ref.invalidate(unreadNotificationsProvider),
    );
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.invalidate(unreadNotificationsProvider),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final signedIn = ref.watch(authUserProvider).value != null;
    final hasServer = ref.watch(notificationsRepositoryProvider) != null;
    if (!signedIn || !hasServer) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final unread = ref.watch(unreadNotificationsProvider).value ?? 0;
    return IconButton(
      key: const Key('notifications-bell'),
      tooltip: unread == 0
          ? l10n.notificationsTitle
          : l10n.notificationsUnread(unread),
      onPressed: () => context.push(AppRoutes.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: Icon(
          unread > 0 ? Icons.notifications : Icons.notifications_outlined,
        ),
      ),
    );
  }
}
