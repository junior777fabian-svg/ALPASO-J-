import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/profile/domain/support_case.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Las consultas de la cuenta en sesión, de la más reciente a la más
/// antigua (parte 9G). Se vuelve a pedir cada vez que se abre la pantalla.
final mySupportCasesProvider = FutureProvider.autoDispose<List<SupportCase>>((
  ref,
) {
  final repository = ref.watch(profileRepositoryProvider);
  if (repository == null) return Future.value(const []);
  return repository.mySupportCases();
});
