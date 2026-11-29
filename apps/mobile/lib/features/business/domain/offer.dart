import 'package:alpaso/features/business/domain/photo.dart';

/// Reglas de la plataforma que el modo negocio necesita conocer. Vienen de
/// `get_public_settings`.
class PlatformRules {
  const PlatformRules({required this.blockHours, required this.alcoholEnabled});

  factory PlatformRules.fromSettings(Map<String, dynamic> settings) =>
      PlatformRules(
        blockHours: [
          for (final h
              in (settings['booking_blocks_hours'] as List?) ?? const [])
            (h as num).toInt(),
        ],
        alcoholEnabled: settings['alcohol_enabled'] == true,
      );

  /// Bloques de horas que se pueden vender, por ejemplo [4, 6, 8, 12, 24].
  final List<int> blockHours;
  final bool alcoholEnabled;
}

/// Tipo de cuarto con sus tarifas y sus cuartos.
class RoomTypeDraft {
  const RoomTypeDraft({
    required this.name,
    this.description = '',
    this.maxGuests = 2,
    this.hasJacuzzi = false,
    this.hasTv = false,
    this.hasAirConditioning = false,
    this.isActive = true,
    this.rates = const {},
    this.rooms = const [],
  });

  final String name;
  final String description;
  final int maxGuests;
  final bool hasJacuzzi;
  final bool hasTv;
  final bool hasAirConditioning;
  final bool isActive;

  /// Horas → céntimos.
  final Map<int, int> rates;

  /// Números de cuarto: "201", "202"…
  final List<String> rooms;
}

class RoomType {
  const RoomType({
    required this.id,
    required this.draft,
    this.photos = const [],
  });

  factory RoomType.fromJson(
    Map<String, dynamic> json, {
    String Function(String path)? photoUrl,
  }) {
    final rates = <int, int>{
      for (final r
          in ((json['rates'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
        (r['block_hours'] as num).toInt(): (r['price_cents'] as num).toInt(),
    };
    final rooms = [
      for (final r
          in ((json['rooms'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
        r['label'] as String,
    ]..sort();
    final photos = [
      for (final p
          in ((json['room_type_photos'] as List?) ?? const [])
              .cast<Map<String, dynamic>>())
        Photo(
          id: p['id'] as String,
          storagePath: p['storage_path'] as String,
          url: photoUrl?.call(p['storage_path'] as String) ?? '',
          kind: PhotoKind.fromDb(p['kind'] as String),
        ),
    ];
    return RoomType(
      id: json['id'] as String,
      photos: photos,
      draft: RoomTypeDraft(
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        maxGuests: (json['max_guests'] as num?)?.toInt() ?? 2,
        hasJacuzzi: (json['has_jacuzzi'] as bool?) ?? false,
        hasTv: (json['has_tv'] as bool?) ?? false,
        hasAirConditioning: (json['has_air_conditioning'] as bool?) ?? false,
        isActive: (json['is_active'] as bool?) ?? true,
        rates: rates,
        rooms: rooms,
      ),
    );
  }

  final String id;
  final RoomTypeDraft draft;
  final List<Photo> photos;

  bool hasPhoto(PhotoKind kind) => photos.any((p) => p.kind == kind);

  /// Etiquetas de foto que faltan para publicar, igual que el servidor.
  List<PhotoKind> get missingPhotos => [
    if (!hasPhoto(PhotoKind.room)) PhotoKind.room,
    if (!hasPhoto(PhotoKind.bathroom)) PhotoKind.bathroom,
    if (draft.hasJacuzzi && !hasPhoto(PhotoKind.jacuzzi)) PhotoKind.jacuzzi,
  ];

  /// Listo para publicarse: activo, con precio, con al menos un cuarto y con
  /// sus fotos.
  bool get isReady =>
      draft.isActive &&
      draft.rates.isNotEmpty &&
      draft.rooms.isNotEmpty &&
      missingPhotos.isEmpty;
}

enum ProductCategory {
  drinks('drinks'),
  snacks('snacks'),
  personalCare('personal_care'),
  alcohol('alcohol'),
  other('other');

  const ProductCategory(this.db);

  final String db;

  static ProductCategory fromDb(String value) =>
      values.firstWhere((c) => c.db == value, orElse: () => other);
}

class ProductDraft {
  const ProductDraft({
    required this.name,
    required this.category,
    required this.priceCents,
    this.description = '',
    this.isAvailable = true,
  });

  final String name;
  final String description;
  final ProductCategory category;
  final int priceCents;
  final bool isAvailable;

  Map<String, dynamic> toJson() => {
    'name': name.trim(),
    'description': description.trim(),
    'category': category.db,
    'price_cents': priceCents,
    'is_available': isAvailable,
  };
}

class Product {
  const Product({required this.id, required this.draft, this.photo});

  /// [photoUrl] arma la dirección pública de la foto a partir de su ruta.
  factory Product.fromJson(
    Map<String, dynamic> json, {
    String Function(String path)? photoUrl,
  }) {
    final path = json['photo_path'] as String?;
    return Product(
      id: json['id'] as String,
      draft: ProductDraft(
        name: json['name'] as String,
        description: (json['description'] as String?) ?? '',
        category: ProductCategory.fromDb(json['category'] as String),
        priceCents: (json['price_cents'] as num).toInt(),
        isAvailable: (json['is_available'] as bool?) ?? true,
      ),
      photo: path == null || photoUrl == null
          ? null
          : Photo(
              id: json['id'] as String,
              storagePath: path,
              url: photoUrl(path),
            ),
    );
  }

  final String id;
  final ProductDraft draft;

  /// Foto del extra (parte 8D). Nula si no tiene.
  final Photo? photo;
}
