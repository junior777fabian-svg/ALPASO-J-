import 'package:alpaso/features/auth/domain/auth_failure.dart';
import 'package:alpaso/features/profile/domain/profile.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Lectura y cambios del perfil de la cuenta en sesión.
abstract interface class ProfileRepository {
  /// El perfil de la cuenta en sesión. Lo crea el servidor al registrarse.
  Future<Profile> fetchMine();

  /// Cambia el nombre. Es lo único del perfil que la app puede escribir.
  Future<Profile> updateFullName(String fullName);

  /// La cuenta declara ser mayor de 18. El servidor guarda la fecha; repetir
  /// la llamada no la cambia.
  Future<DateTime> confirmAdult();

  /// Pide un código para verificar el celular. Con el conector demo
  /// devuelve el código para mostrarlo rotulado; con uno real, nulo.
  Future<String?> requestPhoneCode(String phone);

  /// Comprueba el código. Devuelve el celular verificado.
  Future<String> verifyPhoneCode(String code);

  /// Abre una incidencia de soporte.
  Future<void> createSupportCase(String subject, String message);

  /// Las consultas de la cuenta, con la respuesta si ya la hay (parte 9G).
  Future<List<SupportCase>> mySupportCases();

  /// Elimina la cuenta y sus datos personales. Después hay que cerrar la
  /// sesión local.
  Future<void> deleteMyAccount();
}

class SupabaseProfileRepository implements ProfileRepository {
  SupabaseProfileRepository(this._client);

  final sb.SupabaseClient _client;

  static const _columns =
      'id, full_name, adult_confirmed_at, is_blocked, phone, phone_verified_at';

  String get _userId {
    final id = _client.auth.currentUser?.id;
    if (id == null) {
      throw const AuthFailure(AuthFailureReason.unknown, 'sin sesión');
    }
    return id;
  }

  @override
  Future<Profile> fetchMine() => _guard(() async {
    final row = await _client
        .from('profiles')
        .select(_columns)
        .eq('id', _userId)
        .single();
    return Profile.fromJson(row);
  });

  @override
  Future<Profile> updateFullName(String fullName) => _guard(() async {
    final row = await _client
        .from('profiles')
        .update({'full_name': fullName.trim()})
        .eq('id', _userId)
        .select(_columns)
        .single();
    return Profile.fromJson(row);
  });

  @override
  Future<DateTime> confirmAdult() => _guard(() async {
    final value = await _client.rpc<String>('confirm_adult');
    return DateTime.parse(value);
  });

  @override
  Future<String?> requestPhoneCode(String phone) => _guard(() async {
    final json = await _client.rpc<Map<String, dynamic>>(
      'request_phone_code',
      params: {'p_phone': phone},
    );
    return json['demo_code'] as String?;
  });

  @override
  Future<String> verifyPhoneCode(String code) => _guard(() async {
    final phone = await _client.rpc<String?>(
      'verify_phone_code',
      params: {'p_code': code},
    );
    // Nulo: código incorrecto. El servidor ya contó el intento.
    if (phone == null) throw const AuthFailure(AuthFailureReason.wrongCode);
    return phone;
  });

  @override
  Future<void> createSupportCase(String subject, String message) =>
      _guard(() async {
        await _client.rpc<String>(
          'create_support_case',
          params: {'p_subject': subject.trim(), 'p_message': message.trim()},
        );
      });

  @override
  Future<List<SupportCase>> mySupportCases() => _guard(() async {
    // El administrador ve todas: se filtra por la cuenta.
    final rows = await _client
        .from('support_cases')
        .select(SupportCase.columns)
        .eq('user_id', _userId)
        .order('created_at', ascending: false)
        .limit(30);
    return rows.map(SupportCase.fromJson).toList();
  });

  @override
  Future<void> deleteMyAccount() => _guard(() async {
    await _client.rpc<void>('delete_my_account');
  });

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on sb.PostgrestException catch (error) {
      throw AuthFailure(switch (error.message) {
        'active_bookings' => AuthFailureReason.activeBookings,
        'owns_lodgings' => AuthFailureReason.ownsLodgings,
        'too_many_cases' ||
        'too_many_requests' ||
        'too_many_attempts' => AuthFailureReason.rateLimited,
        'invalid_phone' => AuthFailureReason.invalidPhone,
        'phone_in_use' => AuthFailureReason.phoneInUse,
        'wrong_code' || 'code_expired' => AuthFailureReason.wrongCode,
        _ => AuthFailureReason.unknown,
      }, '${error.code}: ${error.message}');
    } on Exception catch (error) {
      throw AuthFailure(AuthFailureReason.network, '$error');
    }
  }
}
