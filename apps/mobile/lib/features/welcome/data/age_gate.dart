import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Dónde se recuerda que en este teléfono ya se confirmó la mayoría de edad.
abstract interface class AgeGateStore {
  bool get accepted;
  Future<void> accept();
}

class PrefsAgeGateStore implements AgeGateStore {
  PrefsAgeGateStore(this._prefs);

  static const _key = 'age_gate_accepted_v1';
  final SharedPreferences _prefs;

  @override
  bool get accepted => _prefs.getBool(_key) ?? false;

  @override
  Future<void> accept() => _prefs.setBool(_key, true);
}

/// Se define al arrancar (bootstrap) y en las pruebas.
final ageGateStoreProvider = Provider<AgeGateStore>(
  (ref) =>
      throw UnimplementedError('ageGateStoreProvider se define al arrancar'),
);

/// Si en este teléfono ya se confirmó tener 18 años o más (C1, parte 8F).
class AgeGateNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(ageGateStoreProvider).accepted;

  Future<void> accept() async {
    await ref.read(ageGateStoreProvider).accept();
    state = true;
  }
}

final ageAcceptedProvider = NotifierProvider<AgeGateNotifier, bool>(
  AgeGateNotifier.new,
);
