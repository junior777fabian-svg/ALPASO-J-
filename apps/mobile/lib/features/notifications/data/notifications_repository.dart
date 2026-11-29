import 'package:alpaso/features/notifications/domain/app_notification.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Avisos de la cuenta en sesión. Las pruebas usan una versión falsa.
abstract interface class NotificationsRepository {
  /// Los más recientes primero.
  Future<List<AppNotification>> list();

  Future<int> unreadCount();

  Future<void> markAllRead();
}

class SupabaseNotificationsRepository implements NotificationsRepository {
  SupabaseNotificationsRepository(this._client);

  final sb.SupabaseClient _client;

  // Las reglas del servidor dejan ver solo los avisos propios.
  @override
  Future<List<AppNotification>> list() async {
    final rows = await _client
        .from('notifications')
        .select(AppNotification.columns)
        .order('created_at', ascending: false)
        .limit(50);
    return rows.map(AppNotification.fromJson).toList();
  }

  @override
  Future<int> unreadCount() async {
    final response = await _client
        .from('notifications')
        .select('id')
        .isFilter('read_at', null)
        .count(sb.CountOption.exact);
    return response.count;
  }

  @override
  Future<void> markAllRead() => _client.rpc<int>('mark_notifications_read');
}
