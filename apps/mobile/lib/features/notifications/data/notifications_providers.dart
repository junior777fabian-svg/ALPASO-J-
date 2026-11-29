import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/notifications/data/notifications_repository.dart';
import 'package:alpaso/features/notifications/domain/app_notification.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Nulo cuando la app corre sin servidor.
final notificationsRepositoryProvider = Provider<NotificationsRepository?>((
  ref,
) {
  final client = ref.watch(supabaseClientProvider);
  return client == null ? null : SupabaseNotificationsRepository(client);
});

final notificationsProvider = FutureProvider<List<AppNotification>>((
  ref,
) async {
  final user = await ref.watch(authUserProvider.future);
  final repository = ref.watch(notificationsRepositoryProvider);
  if (user == null || repository == null) return const [];
  return repository.list();
});

/// Avisos sin leer. Si falla (sin conexión), cero: el número es una ayuda,
/// no algo que deba mostrar un error.
final unreadNotificationsProvider = FutureProvider<int>((ref) async {
  final user = await ref.watch(authUserProvider.future);
  final repository = ref.watch(notificationsRepositoryProvider);
  if (user == null || repository == null) return 0;
  try {
    return await repository.unreadCount();
  } on Exception {
    return 0;
  }
});
