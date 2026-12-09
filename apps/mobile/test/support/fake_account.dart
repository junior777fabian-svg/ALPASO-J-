import 'dart:async';

import 'package:alpaso/features/auth/data/auth_repository.dart';
import 'package:alpaso/features/auth/domain/app_user.dart';
import 'package:alpaso/features/auth/domain/auth_failure.dart';
import 'package:alpaso/features/profile/data/profile_repository.dart';
import 'package:alpaso/features/profile/domain/profile.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';

/// Servidor de cuentas en memoria, para pruebas de pantalla.
class FakeAccountServer {
  final _users = <String, ({AppUser user, String password})>{};
  final profiles = <String, Profile>{};
  final _changes = StreamController<AppUser?>.broadcast();
  AppUser? currentUser;

  /// Si no es nulo, la próxima operación falla con este motivo.
  AuthFailureReason? nextFailure;

  /// Si es verdadero, `confirmAdult` falla siempre.
  bool failConfirmAdult = false;

  final supportCases = <String>[];

  /// Parte 9G: las consultas como las devuelve el servidor, con respuesta
  /// o sin ella.
  final cases = <SupportCase>[];

  /// Correos a los que se pidió un código para crear contraseña (9B).
  final resetRequests = <String>[];

  /// El código que "llega" al correo en las pruebas.
  static const resetCode = '246810';

  /// La contraseña guardada de una cuenta, para comprobar cambios.
  String? passwordOf(String email) => _users[email]?.password;
  final deleted = <String>{};

  /// Si no es nulo, eliminar la cuenta falla con este motivo.
  AuthFailureReason? deleteFailure;

  int _ids = 0;

  /// Crea una cuenta ya existente en el servidor.
  AppUser seed({
    required String email,
    required String password,
    String fullName = '',
    bool adult = true,
    bool phoneVerified = true,
  }) {
    final user = AppUser(id: 'u${_ids++}', email: email);
    _users[email] = (user: user, password: password);
    profiles[user.id] = Profile(
      id: user.id,
      fullName: fullName,
      adultConfirmedAt: adult ? DateTime.utc(2026, 1, 1) : null,
      isBlocked: false,
      phone: phoneVerified ? '+51987654321' : null,
      phoneVerifiedAt: phoneVerified ? DateTime.utc(2026, 1, 1) : null,
    );
    return user;
  }

  void _maybeFail() {
    final reason = nextFailure;
    if (reason != null) {
      nextFailure = null;
      throw AuthFailure(reason, 'falla de prueba');
    }
  }

  void _setUser(AppUser? user) {
    currentUser = user;
    _changes.add(user);
  }

  late final AuthRepository auth = _FakeAuth(this);
  late final ProfileRepository profileRepository = _FakeProfiles(this);
}

class _FakeAuth implements AuthRepository {
  _FakeAuth(this.server);

  final FakeAccountServer server;

  @override
  AppUser? get currentUser => server.currentUser;

  @override
  Stream<AppUser?> watchUser() async* {
    yield server.currentUser;
    yield* server._changes.stream;
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String fullName,
  }) async {
    server._maybeFail();
    if (server._users.containsKey(email.trim())) {
      throw const AuthFailure(AuthFailureReason.emailInUse);
    }
    final user = server.seed(
      email: email.trim(),
      password: password,
      fullName: fullName.trim(),
      adult: false,
      phoneVerified: false,
    );
    server._setUser(user);
    return user;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    server._maybeFail();
    final entry = server._users[email.trim()];
    if (entry == null || entry.password != password) {
      throw const AuthFailure(AuthFailureReason.invalidCredentials);
    }
    server._setUser(entry.user);
    return entry.user;
  }

  @override
  Future<void> signOut() => _signOut();

  @override
  Future<void> signOutLocally() => _signOut();

  @override
  Future<void> sendPasswordResetCode(String email) async {
    server._maybeFail();
    server.resetRequests.add(email.trim());
  }

  @override
  Future<AppUser> verifyPasswordResetCode({
    required String email,
    required String code,
  }) async {
    server._maybeFail();
    final entry = server._users[email.trim()];
    if (entry == null ||
        !server.resetRequests.contains(email.trim()) ||
        code.trim() != FakeAccountServer.resetCode) {
      throw const AuthFailure(AuthFailureReason.wrongCode);
    }
    server._setUser(entry.user);
    return entry.user;
  }

  @override
  Future<void> setNewPassword(String newPassword) async {
    server._maybeFail();
    final user = server.currentUser!;
    if (server._users[user.email]!.password == newPassword) {
      throw const AuthFailure(AuthFailureReason.samePassword);
    }
    server._users[user.email] = (user: user, password: newPassword);
  }

  @override
  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    server._maybeFail();
    final user = server.currentUser!;
    if (server._users[user.email]!.password != currentPassword) {
      throw const AuthFailure(AuthFailureReason.wrongCurrentPassword);
    }
    if (newPassword == currentPassword) {
      throw const AuthFailure(AuthFailureReason.samePassword);
    }
    server._users[user.email] = (user: user, password: newPassword);
  }

  /// Como el servidor real: avisa que no hay sesión y todavía tarda un poco
  /// en terminar. Mientras tanto la pantalla ya se redibujó sin sesión
  /// (reporte local 7C: así se perdía el borrado de la copia de reservas).
  Future<void> _signOut() async {
    server._setUser(null);
    await Future<void>.delayed(const Duration(milliseconds: 300));
  }
}

class _FakeProfiles implements ProfileRepository {
  _FakeProfiles(this.server);

  final FakeAccountServer server;

  String get _id => server.currentUser!.id;

  @override
  Future<Profile> fetchMine() async {
    server._maybeFail();
    return server.profiles[_id]!;
  }

  @override
  Future<Profile> updateFullName(String fullName) async {
    server._maybeFail();
    return server.profiles[_id] = server.profiles[_id]!.copyWith(
      fullName: fullName.trim(),
    );
  }

  String? _pendingPhone;

  @override
  Future<String?> requestPhoneCode(String phone) async {
    final digits = phone.replaceAll(RegExp('[^0-9]'), '');
    if (!RegExp(r'^9\d{8}$').hasMatch(digits)) {
      throw const AuthFailure(AuthFailureReason.invalidPhone);
    }
    _pendingPhone = '+51$digits';
    return '123456';
  }

  @override
  Future<String> verifyPhoneCode(String code) async {
    if (code.trim() != '123456' || _pendingPhone == null) {
      throw const AuthFailure(AuthFailureReason.wrongCode);
    }
    server.profiles[_id] = server.profiles[_id]!.copyWith(
      phone: _pendingPhone,
      phoneVerifiedAt: DateTime.utc(2026, 11, 19),
    );
    return _pendingPhone!;
  }

  @override
  Future<void> createSupportCase(String subject, String message) async {
    server._maybeFail();
    server.supportCases.add('$subject: $message');
    server.cases.add(
      SupportCase(
        id: 'case${server.cases.length}',
        subject: subject.trim(),
        message: message.trim(),
        createdAt: DateTime(2026, 11, 19, 20),
      ),
    );
  }

  @override
  Future<List<SupportCase>> mySupportCases() async {
    server._maybeFail();
    return server.cases.reversed.toList();
  }

  @override
  Future<void> deleteMyAccount() async {
    final reason = server.deleteFailure;
    if (reason != null) throw AuthFailure(reason);
    server.deleted.add(_id);
  }

  @override
  Future<DateTime> confirmAdult() async {
    if (server.failConfirmAdult) {
      throw const AuthFailure(AuthFailureReason.network);
    }
    final profile = server.profiles[_id]!;
    final at = profile.adultConfirmedAt ?? DateTime.utc(2026, 11, 18);
    server.profiles[_id] = profile.copyWith(adultConfirmedAt: at);
    return at;
  }
}
