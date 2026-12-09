import 'dart:async';

import 'package:alpaso/features/auth/domain/app_user.dart';
import 'package:alpaso/features/auth/domain/auth_failure.dart';
import 'package:supabase_flutter/supabase_flutter.dart' as sb;

/// Registro, inicio y cierre de sesión.
///
/// Las pantallas solo conocen esta interfaz. Las pruebas de pantalla usan una
/// versión falsa; las pruebas contra el servidor usan [SupabaseAuthRepository].
abstract interface class AuthRepository {
  /// La cuenta con sesión ahora mismo, o nulo.
  AppUser? get currentUser;

  /// Emite la cuenta actual al suscribirse y cada vez que cambia.
  Stream<AppUser?> watchUser();

  /// Crea la cuenta. Del registro el servidor solo toma el nombre.
  ///
  /// Lanza [AuthFailure] con `emailNotConfirmed` si la cuenta se creó pero el
  /// servidor exige confirmar el correo antes de iniciar sesión.
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();

  /// Envía al correo un código de 6 dígitos para crear una contraseña nueva
  /// (parte 9B). El servidor responde igual aunque no exista la cuenta, para
  /// no revelar qué correos están registrados.
  Future<void> sendPasswordResetCode(String email);

  /// Comprueba el código del correo y abre la sesión de esa cuenta. Después
  /// se llama a [setNewPassword], sin pedir la contraseña anterior.
  ///
  /// Lanza [AuthFailure] con `wrongCode` si el código no es el correcto o
  /// venció.
  Future<AppUser> verifyPasswordResetCode({
    required String email,
    required String code,
  });

  /// Pone la contraseña nueva a la cuenta que entró con el código.
  Future<void> setNewPassword(String newPassword);

  /// Cambia la contraseña de la cuenta con sesión. El servidor exige la
  /// actual (`require_current_password` en `supabase/config.toml`).
  ///
  /// Lanza [AuthFailure] con `wrongCurrentPassword` si la actual no es la
  /// correcta y con `samePassword` si la nueva es igual.
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Cierra la sesión solo en este teléfono, sin avisar al servidor. Se usa
  /// cuando la cuenta ya no existe allá.
  Future<void> signOutLocally();
}

/// Implementación sobre el servicio de cuentas de Supabase.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._auth);

  final sb.GoTrueClient _auth;

  @override
  AppUser? get currentUser => _toUser(_auth.currentUser);

  @override
  Stream<AppUser?> watchUser() async* {
    yield currentUser;
    yield* _auth.onAuthStateChange
        .map((state) => _toUser(state.session?.user))
        .distinct();
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  }) => _guard(() async {
    final response = await _auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
    final user = _toUser(response.session?.user);
    if (user == null) {
      // Sin sesión: el servidor pide confirmar el correo. En demo esto
      // significa que el proyecto quedó mal configurado (ver 1D).
      throw const AuthFailure(AuthFailureReason.emailNotConfirmed);
    }
    return user;
  });

  @override
  Future<AppUser> signIn({required String email, required String password}) =>
      _guard(() async {
        final response = await _auth.signInWithPassword(
          email: email.trim(),
          password: password,
        );
        final user = _toUser(response.session?.user);
        if (user == null) {
          throw const AuthFailure(AuthFailureReason.unknown, 'sin sesión');
        }
        return user;
      });

  @override
  Future<void> signOut() => _guard(_auth.signOut);

  @override
  Future<void> signOutLocally() =>
      _guard(() => _auth.signOut(scope: sb.SignOutScope.local));

  @override
  Future<void> sendPasswordResetCode(String email) =>
      _guard(() => _auth.resetPasswordForEmail(email.trim()));

  @override
  Future<AppUser> verifyPasswordResetCode({
    required String email,
    required String code,
  }) => _guard(() async {
    final response = await _auth.verifyOTP(
      type: sb.OtpType.recovery,
      email: email.trim(),
      token: code.trim(),
    );
    final user = _toUser(response.session?.user);
    if (user == null) throw const AuthFailure(AuthFailureReason.wrongCode);
    return user;
  });

  @override
  Future<void> setNewPassword(String newPassword) =>
      _guard(() => _auth.updateUser(sb.UserAttributes(password: newPassword)));

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) => _guard(
    () => _auth.updateUser(
      sb.UserAttributes(
        password: newPassword,
        currentPassword: currentPassword,
      ),
    ),
  );

  static AppUser? _toUser(sb.User? user) =>
      user == null ? null : AppUser(id: user.id, email: user.email ?? '');

  static Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on AuthFailure {
      rethrow;
    } on sb.AuthException catch (error) {
      throw mapAuthException(error);
    } on TimeoutException catch (error) {
      throw AuthFailure(AuthFailureReason.network, '$error');
    } on Exception catch (error) {
      // Sin red, el cliente HTTP lanza SocketException o ClientException.
      throw AuthFailure(AuthFailureReason.network, '$error');
    }
  }
}

/// Traduce el error del servicio de cuentas a un motivo de la app.
AuthFailure mapAuthException(sb.AuthException error) {
  if (error is sb.AuthRetryableFetchException) {
    return AuthFailure(AuthFailureReason.network, error.message);
  }
  final reason = switch (error.code) {
    'invalid_credentials' => AuthFailureReason.invalidCredentials,
    'user_already_exists' || 'email_exists' => AuthFailureReason.emailInUse,
    'weak_password' => AuthFailureReason.weakPassword,
    'email_address_invalid' ||
    'validation_failed' => AuthFailureReason.invalidEmail,
    'email_not_confirmed' => AuthFailureReason.emailNotConfirmed,
    'over_request_rate_limit' ||
    'over_email_send_rate_limit' => AuthFailureReason.rateLimited,
    'signup_disabled' ||
    'email_provider_disabled' => AuthFailureReason.signupDisabled,
    'user_banned' => AuthFailureReason.blocked,
    'otp_expired' => AuthFailureReason.wrongCode,
    'current_password_invalid' ||
    'current_password_required' => AuthFailureReason.wrongCurrentPassword,
    'same_password' => AuthFailureReason.samePassword,
    _ => AuthFailureReason.unknown,
  };
  return AuthFailure(reason, '${error.code}: ${error.message}');
}
