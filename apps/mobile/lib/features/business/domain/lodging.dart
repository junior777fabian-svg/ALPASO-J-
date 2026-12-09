import 'package:alpaso/features/business/domain/booking_pause.dart';
import 'package:latlong2/latlong.dart';

/// Estado de revisión de un hostal. Lo cambia solo el servidor.
enum LodgingStatus {
  draft,
  pendingReview,
  published,
  rejected,
  suspended;

  static LodgingStatus fromDb(String value) => switch (value) {
    'pending_review' => pendingReview,
    'published' => published,
    'rejected' => rejected,
    'suspended' => suspended,
    _ => draft,
  };

  /// El dueño puede enviarlo a revisión.
  bool get canSubmit => this == draft || this == rejected;
}

class District {
  const District({
    required this.id,
    required this.name,
    required this.province,
    this.center,
    this.radiusKm,
  });

  factory District.fromJson(Map<String, dynamic> json) => District(
    id: json['id'] as int,
    name: json['name'] as String,
    province: json['province'] as String,
    center: json['center_latitude'] == null || json['center_longitude'] == null
        ? null
        : LatLng(
            (json['center_latitude'] as num).toDouble(),
            (json['center_longitude'] as num).toDouble(),
          ),
    radiusKm: (json['radius_km'] as num?)?.toDouble(),
  );

  final int id;
  final String name;
  final String province;

  /// Punto céntrico aproximado. Solo para mover el mapa y avisar.
  final LatLng? center;

  /// Radio aproximado de la zona urbana.
  final double? radiusKm;

  /// Kilómetros desde el centro del distrito hasta [point], o nulo si no se
  /// conoce el centro.
  double? kmFromCenter(LatLng point) => center == null
      ? null
      : const Distance().as(LengthUnit.Meter, center!, point) / 1000;

  /// Si [point] quedó claramente fuera del distrito. Es un aviso
  /// aproximado: no bloquea nada.
  bool isFar(LatLng point) {
    final km = kmFromCenter(point);
    return km != null && radiusKm != null && km > radiusKm!;
  }
}

/// Datos del hostal que escribe el dueño.
class LodgingDraft {
  const LodgingDraft({
    required this.name,
    required this.districtId,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.addressReference = '',
    this.description = '',
    this.hasParking = false,
    this.hasWifi = false,
    this.cleaningMinutes = 30,
    this.houseRules = '',
  });

  final String name;
  final int districtId;
  final String address;
  final String addressReference;
  final double latitude;
  final double longitude;
  final String description;
  final bool hasParking;
  final bool hasWifi;
  final int cleaningMinutes;

  /// Reglas del hostal que ve el cliente en la ficha (parte 8E).
  final String houseRules;

  /// Columnas que el dueño puede escribir en `lodgings`.
  Map<String, dynamic> toUpdateJson() => {
    'name': name.trim(),
    'district_id': districtId,
    'address': address.trim(),
    'address_reference': addressReference.trim(),
    'latitude': latitude,
    'longitude': longitude,
    'description': description.trim(),
    'has_parking': hasParking,
    'has_wifi': hasWifi,
    'cleaning_minutes': cleaningMinutes,
    'house_rules': houseRules.trim(),
  };
}

class Lodging {
  const Lodging({
    required this.id,
    required this.draft,
    required this.districtName,
    required this.status,
    this.reviewNote = '',
    this.isOwner = true,
    this.pause = BookingPause.open,
    this.receptionPhone,
    this.ratingAvg,
    this.ratingCount = 0,
  });

  factory Lodging.fromJson(Map<String, dynamic> json) => Lodging(
    id: json['id'] as String,
    // En "mis hostales" llega el rol de la cuenta; si no, se asume dueño
    // (la ficha la abre quien la administra).
    isOwner: switch (json['lodging_members']) {
      [{'role': final String role}, ...] => role == 'owner',
      _ => true,
    },
    districtName: switch (json['districts']) {
      {'name': final String name} => name,
      _ => '',
    },
    status: LodgingStatus.fromDb(json['status'] as String),
    reviewNote: (json['review_note'] as String?) ?? '',
    pause: BookingPause.fromJson(json),
    receptionPhone: receptionPhoneFrom(json['lodging_contacts']),
    ratingAvg: (json['rating_avg'] as num?)?.toDouble(),
    ratingCount: (json['rating_count'] as num?)?.toInt() ?? 0,
    draft: LodgingDraft(
      name: json['name'] as String,
      districtId: json['district_id'] as int,
      address: json['address'] as String,
      addressReference: (json['address_reference'] as String?) ?? '',
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      description: (json['description'] as String?) ?? '',
      hasParking: (json['has_parking'] as bool?) ?? false,
      hasWifi: (json['has_wifi'] as bool?) ?? false,
      cleaningMinutes: (json['cleaning_minutes'] as int?) ?? 30,
      houseRules: (json['house_rules'] as String?) ?? '',
    ),
  );

  final String id;
  final LodgingDraft draft;
  final String districtName;
  final LodgingStatus status;

  /// Motivo del último rechazo, si lo hubo.
  final String reviewNote;

  /// La cuenta es dueña; si no, es recepcionista.
  final bool isOwner;

  /// Si dejó de recibir reservas (parte 9C).
  final BookingPause pause;

  /// Teléfono de recepción en formato internacional, o nulo (parte 9C).
  final String? receptionPhone;

  /// Promedio de calificaciones (parte 9G). Nulo con menos de 3.
  final double? ratingAvg;
  final int ratingCount;

  String get name => draft.name;
}
