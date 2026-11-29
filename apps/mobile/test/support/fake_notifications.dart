import 'package:alpaso/features/notifications/data/notifications_repository.dart';
import 'package:alpaso/features/notifications/domain/app_notification.dart';

/// Avisos en memoria.
class FakeNotificationsServer implements NotificationsRepository {
  final items = <AppNotification>[];
  int markedRead = 0;

  void seed({
    String kind = 'booking_confirmed',
    String title = 'Reserva confirmada',
    String body = 'Hostal Sol · llegada hoy 21:00. Tu código: K7X9QA.',
    String? bookingId = 'b0',
    String? lodgingId = 'l1',
    DateTime? at,
    bool read = false,
  }) {
    final when = at ?? DateTime(2026, 11, 19, 19, 30);
    items.insert(
      0,
      AppNotification(
        id: 'n${items.length}',
        kind: kind,
        title: title,
        body: body,
        createdAt: when,
        bookingId: bookingId,
        lodgingId: lodgingId,
        readAt: read ? when : null,
      ),
    );
  }

  @override
  Future<List<AppNotification>> list() async => List.of(items);

  @override
  Future<int> unreadCount() async => items.where((n) => n.isUnread).length;

  @override
  Future<void> markAllRead() async {
    markedRead++;
    for (var i = 0; i < items.length; i++) {
      final n = items[i];
      items[i] = AppNotification(
        id: n.id,
        kind: n.kind,
        title: n.title,
        body: n.body,
        createdAt: n.createdAt,
        bookingId: n.bookingId,
        lodgingId: n.lodgingId,
        readAt: n.readAt ?? n.createdAt,
      );
    }
  }
}
