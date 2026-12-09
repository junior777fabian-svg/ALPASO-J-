import 'package:alpaso/features/business/domain/business_failure.dart';
import 'package:alpaso/features/business/domain/lodging.dart';
import 'package:alpaso/features/business/domain/offer.dart';
import 'package:alpaso/features/business/domain/photo.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Lo que el modo negocio pide al servidor.
abstract interface class BusinessRepository {
  Future<List<District>> districts();

  /// Hostales donde la cuenta en sesión es dueña o recepcionista.
  Future<List<Lodging>> myLodgings();

  Future<Lodging> lodging(String id);

  /// Registra un hostal en borrador y devuelve su id.
  Future<String> createLodging(LodgingDraft draft);

  Future<void> updateLodging(String id, LodgingDraft draft);

  /// Envía el hostal a revisión.
  Future<void> submitLodging(String id);

  /// Deja de recibir reservas: [minutes] de 15 a 1440, o nulo hasta volver
  /// a abrir. Lo puede hacer el dueño o un recepcionista (parte 9C).
  Future<void> pauseBookings(String lodgingId, {int? minutes});

  /// Vuelve a recibir reservas.
  Future<void> resumeBookings(String lodgingId);

  /// Pone, cambia o (en blanco) quita el teléfono de recepción. Solo el
  /// dueño. Devuelve el número guardado, o nulo si se quitó.
  Future<String?> setReceptionPhone(String lodgingId, String phone);

  Future<PlatformRules> platformRules();

  Future<List<RoomType>> roomTypes(String lodgingId);

  /// Crea ([roomTypeId] nulo) o edita un tipo de cuarto con sus tarifas y
  /// cuartos, todo o nada. Devuelve su id.
  Future<String> saveRoomType(
    String lodgingId,
    RoomTypeDraft draft, {
    String? roomTypeId,
  });

  Future<void> deleteRoomType(String roomTypeId);

  Future<List<Product>> products(String lodgingId);

  Future<void> saveProduct(
    String lodgingId,
    ProductDraft draft, {
    String? productId,
  });

  Future<void> deleteProduct(String productId);

  /// Pone o cambia la foto de un extra. Borra el archivo anterior.
  Future<void> setProductPhoto(
    String lodgingId,
    Product product,
    PickedPhoto photo,
  );

  /// Quita la foto de un extra y borra su archivo.
  Future<void> removeProductPhoto(Product product);

  Future<List<Photo>> lodgingPhotos(String lodgingId);

  Future<void> addLodgingPhoto(String lodgingId, PickedPhoto photo);

  Future<void> addRoomTypePhoto(
    String lodgingId,
    String roomTypeId,
    PhotoKind kind,
    PickedPhoto photo,
  );

  /// Borra la foto (fila y archivo). [roomType] indica de qué tabla.
  Future<void> deletePhoto(Photo photo, {required bool roomType});
}

class SupabaseBusinessRepository implements BusinessRepository {
  SupabaseBusinessRepository(this._client);

  final sb.SupabaseClient _client;

  static const _lodgingColumns =
      'id, name, description, district_id, address, address_reference, '
      'latitude, longitude, has_parking, has_wifi, cleaning_minutes, status, '
      'house_rules, bookings_paused_at, bookings_paused_until, '
      'review_note, rating_avg, rating_count, districts(name), '
      'lodging_contacts(reception_phone)';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const BusinessFailure(BusinessFailureReason.unknown, 'sin sesión');
    }
    return id;
  }

  @override
  Future<List<District>> districts() => guardBusiness(() async {
    final rows = await _client
        .from('districts')
        .select(
          'id, name, province, center_latitude, center_longitude, radius_km',
        )
        .order('name', ascending: true);
    return rows.map(District.fromJson).toList();
  });

  @override
  Future<List<Lodging>> myLodgings() => guardBusiness(() async {
    final rows = await _client
        .from('lodgings')
        .select('$_lodgingColumns, lodging_members!inner(user_id, role)')
        .eq('lodging_members.user_id', _userId)
        .order('created_at', ascending: true);
    return rows.map(Lodging.fromJson).toList();
  });

  @override
  Future<Lodging> lodging(String id) => guardBusiness(() async {
    final row = await _client
        .from('lodgings')
        .select(_lodgingColumns)
        .eq('id', id)
        .single();
    return Lodging.fromJson(row);
  });

  @override
  Future<String> createLodging(LodgingDraft draft) => guardBusiness(() async {
    final id = await _client.rpc<String>(
      'create_lodging',
      params: {
        'p_name': draft.name.trim(),
        'p_district_id': draft.districtId,
        'p_address': draft.address.trim(),
        'p_address_reference': draft.addressReference.trim(),
        'p_latitude': draft.latitude,
        'p_longitude': draft.longitude,
      },
    );
    // Lo que create_lodging no recibe (descripción, servicios, limpieza).
    await _client.from('lodgings').update(draft.toUpdateJson()).eq('id', id);
    return id;
  });

  @override
  Future<void> updateLodging(String id, LodgingDraft draft) =>
      guardBusiness(() async {
        await _client
            .from('lodgings')
            .update(draft.toUpdateJson())
            .eq('id', id)
            .select('id')
            .single();
      });

  @override
  Future<void> submitLodging(String id) => guardBusiness(() async {
    await _client.rpc<String>('submit_lodging', params: {'p_lodging_id': id});
  });

  @override
  Future<void> pauseBookings(String lodgingId, {int? minutes}) =>
      guardBusiness(() async {
        await _client.rpc<Object?>(
          'host_pause_bookings',
          params: {'p_lodging_id': lodgingId, 'p_minutes': minutes},
        );
      });

  @override
  Future<void> resumeBookings(String lodgingId) => guardBusiness(() async {
    await _client.rpc<Object?>(
      'host_resume_bookings',
      params: {'p_lodging_id': lodgingId},
    );
  });

  @override
  Future<String?> setReceptionPhone(String lodgingId, String phone) =>
      guardBusiness(
        () => _client.rpc<String?>(
          'set_reception_phone',
          params: {'p_lodging_id': lodgingId, 'p_phone': phone.trim()},
        ),
      );

  @override
  Future<PlatformRules> platformRules() => guardBusiness(() async {
    final settings = await _client.rpc<Map<String, dynamic>>(
      'get_public_settings',
    );
    return PlatformRules.fromSettings(settings);
  });

  @override
  Future<List<RoomType>> roomTypes(String lodgingId) => guardBusiness(() async {
    final rows = await _client
        .from('room_types')
        .select(
          'id, name, description, max_guests, has_jacuzzi, has_tv, '
          'has_air_conditioning, is_active, rates(block_hours, price_cents), '
          'rooms(label), room_type_photos(id, kind, storage_path)',
        )
        .eq('lodging_id', lodgingId)
        .order('created_at', ascending: true);
    return [
      for (final row in rows) RoomType.fromJson(row, photoUrl: _photoUrl),
    ];
  });

  @override
  Future<String> saveRoomType(
    String lodgingId,
    RoomTypeDraft draft, {
    String? roomTypeId,
  }) => guardBusiness(
    () => _client.rpc<String>(
      'save_room_type',
      params: {
        'p_lodging_id': lodgingId,
        'p_room_type_id': roomTypeId,
        'p_name': draft.name.trim(),
        'p_description': draft.description.trim(),
        'p_max_guests': draft.maxGuests,
        'p_has_jacuzzi': draft.hasJacuzzi,
        'p_has_tv': draft.hasTv,
        'p_has_air_conditioning': draft.hasAirConditioning,
        'p_is_active': draft.isActive,
        'p_rates': {for (final e in draft.rates.entries) '${e.key}': e.value},
        'p_rooms': draft.rooms,
      },
    ),
  );

  @override
  Future<void> deleteRoomType(String roomTypeId) => guardBusiness(() async {
    await _client
        .from('room_types')
        .delete()
        .eq('id', roomTypeId)
        .select('id')
        .single();
  });

  @override
  Future<List<Product>> products(String lodgingId) => guardBusiness(() async {
    final rows = await _client
        .from('products')
        .select(
          'id, name, description, category, price_cents, is_available, '
          'photo_path',
        )
        .eq('lodging_id', lodgingId)
        .order('created_at', ascending: true);
    return [for (final r in rows) Product.fromJson(r, photoUrl: _photoUrl)];
  });

  @override
  Future<void> saveProduct(
    String lodgingId,
    ProductDraft draft, {
    String? productId,
  }) => guardBusiness(() async {
    if (productId == null) {
      await _client.from('products').insert({
        'lodging_id': lodgingId,
        ...draft.toJson(),
      });
    } else {
      await _client
          .from('products')
          .update(draft.toJson())
          .eq('id', productId)
          .select('id')
          .single();
    }
  });

  @override
  Future<void> deleteProduct(String productId) => guardBusiness(() async {
    await _client
        .from('products')
        .delete()
        .eq('id', productId)
        .select('id')
        .single();
  });

  @override
  Future<void> setProductPhoto(
    String lodgingId,
    Product product,
    PickedPhoto photo,
  ) => guardBusiness(() async {
    final path = await _upload(lodgingId, photo);
    await _client
        .from('products')
        .update({'photo_path': path})
        .eq('id', product.id)
        .select('id')
        .single();
    final old = product.photo?.storagePath;
    if (old != null) await _client.storage.from(_bucket).remove([old]);
  });

  @override
  Future<void> removeProductPhoto(Product product) => guardBusiness(() async {
    final old = product.photo?.storagePath;
    await _client
        .from('products')
        .update({'photo_path': null})
        .eq('id', product.id)
        .select('id')
        .single();
    if (old != null) await _client.storage.from(_bucket).remove([old]);
  });

  static const _bucket = 'lodging-photos';

  String _photoUrl(String path) =>
      _client.storage.from(_bucket).getPublicUrl(path);

  /// Sube el archivo a la carpeta del hostal y devuelve su ruta.
  Future<String> _upload(String lodgingId, PickedPhoto photo) async {
    final name =
        '${DateTime.now().microsecondsSinceEpoch}-${photo.bytes.length}'
        '.${photo.extension}';
    final path = '$lodgingId/$name';
    await _client.storage
        .from(_bucket)
        .uploadBinary(
          path,
          Uint8List.fromList(photo.bytes),
          fileOptions: sb.FileOptions(contentType: photo.mimeType),
        );
    return path;
  }

  @override
  Future<List<Photo>> lodgingPhotos(String lodgingId) =>
      guardBusiness(() async {
        final rows = await _client
            .from('lodging_photos')
            .select('id, storage_path')
            .eq('lodging_id', lodgingId)
            .order('created_at', ascending: true);
        return [
          for (final r in rows)
            Photo(
              id: r['id'] as String,
              storagePath: r['storage_path'] as String,
              url: _photoUrl(r['storage_path'] as String),
            ),
        ];
      });

  @override
  Future<void> addLodgingPhoto(String lodgingId, PickedPhoto photo) =>
      guardBusiness(() async {
        final path = await _upload(lodgingId, photo);
        await _client.from('lodging_photos').insert({
          'lodging_id': lodgingId,
          'storage_path': path,
        });
      });

  @override
  Future<void> addRoomTypePhoto(
    String lodgingId,
    String roomTypeId,
    PhotoKind kind,
    PickedPhoto photo,
  ) => guardBusiness(() async {
    final path = await _upload(lodgingId, photo);
    await _client.from('room_type_photos').insert({
      'room_type_id': roomTypeId,
      'lodging_id': lodgingId,
      'kind': kind.db,
      'storage_path': path,
    });
  });

  @override
  Future<void> deletePhoto(Photo photo, {required bool roomType}) =>
      guardBusiness(() async {
        await _client
            .from(roomType ? 'room_type_photos' : 'lodging_photos')
            .delete()
            .eq('id', photo.id)
            .select('id')
            .single();
        await _client.storage.from(_bucket).remove([photo.storagePath]);
      });
}

/// Convierte los errores del cliente de Supabase en [BusinessFailure].
Future<T> guardBusiness<T>(Future<T> Function() action) async {
  try {
    return await action();
  } on BusinessFailure {
    rethrow;
  } on sb.PostgrestException catch (error) {
    throw BusinessFailure(
      businessReasonFromServer(error.message, error.code),
      '${error.code}: ${error.message}',
      switch (error.details) {
        final String details when details.isNotEmpty => details.split(','),
        _ => const [],
      },
    );
  } on sb.StorageException catch (error) {
    throw BusinessFailure(
      error.statusCode == '403'
          ? BusinessFailureReason.notOwner
          : BusinessFailureReason.network,
      'storage ${error.statusCode}: ${error.message}',
    );
  } on Exception catch (error) {
    throw BusinessFailure(BusinessFailureReason.network, '$error');
  }
}
