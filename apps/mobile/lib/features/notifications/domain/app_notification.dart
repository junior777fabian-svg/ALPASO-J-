import 'package:alpaso/core/time/lima_time.dart';

/// Para quién es el aviso: cambia a dónde lleva al tocarlo.
enum NotificationAudience { customer, host }

/// Un aviso dentro de la app. Lo escribe el servidor (parte 8A).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.bookingId,
    this.lodgingId,
    this.readAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) =>
      AppNotification(
        id: json['id'] as String,
        kind: json['kind'] as String,
        title: json['title'] as String,
        body: (json['body'] as String?) ?? '',
        createdAt: parseLima(json['created_at'] as String),
        bookingId: json['booking_id'] as String?,
        lodgingId: json['lodging_id'] as String?,
        readAt: switch (json['read_at']) {
          final String v => parseLima(v),
          _ => null,
        },
      );

  static const columns =
      'id, kind, title, body, booking_id, lodging_id, created_at, read_at';

  final String id;
  final String kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? bookingId;
  final String? lodgingId;
  final DateTime? readAt;

  bool get isUnread => readAt == null;

  NotificationAudience get audience => kind.startsWith('host_')
      ? NotificationAudience.host
      : NotificationAudience.customer;
}
