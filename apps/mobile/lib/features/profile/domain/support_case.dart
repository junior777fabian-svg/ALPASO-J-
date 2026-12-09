import 'package:alpaso/core/time/lima_time.dart';

/// Una consulta escrita desde Ayuda y, si ya la resolvimos, la respuesta
/// (parte 9G).
class SupportCase {
  const SupportCase({
    required this.id,
    required this.subject,
    required this.message,
    required this.createdAt,
    this.resolution = '',
    this.resolvedAt,
  });

  factory SupportCase.fromJson(Map<String, dynamic> json) => SupportCase(
    id: json['id'] as String,
    subject: json['subject'] as String,
    message: json['message'] as String,
    createdAt: parseLima(json['created_at'] as String),
    resolution: json['status'] == 'resolved'
        ? (json['resolution'] as String?) ?? ''
        : '',
    resolvedAt: switch (json['resolved_at']) {
      final String v when json['status'] == 'resolved' => parseLima(v),
      _ => null,
    },
  );

  static const columns =
      'id, subject, message, status, resolution, created_at, resolved_at';

  final String id;
  final String subject;
  final String message;
  final DateTime createdAt;

  /// La respuesta del equipo. Vacía mientras está pendiente.
  final String resolution;
  final DateTime? resolvedAt;

  bool get isResolved => resolvedAt != null;
}
