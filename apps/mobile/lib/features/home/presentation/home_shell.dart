import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Marco del modo cliente: el contenido de la pestaña activa y la barra
/// inferior.
class HomeShell extends ConsumerWidget {
  const HomeShell({required this.navigationShell, super.key});

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (index) {
          // Un aviso es de la pestaña que lo mostró: no sigue en la otra.
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          // Al entrar a Explorar o a Reservas se busca de nuevo: lo que se
          // vio antes pudo cambiar (reporte local de la etapa 3).
          switch (index) {
            case 0:
              ref.invalidate(searchResultsProvider);
            case 1:
              ref.invalidate(myBookingsProvider);
          }
          navigationShell.goBranch(
            index,
            // Tocar la pestaña en la que ya estás te devuelve a su inicio.
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.explore_outlined),
            selectedIcon: const Icon(Icons.explore),
            label: l10n.tabExplore,
          ),
          NavigationDestination(
            icon: const Icon(Icons.confirmation_number_outlined),
            selectedIcon: const Icon(Icons.confirmation_number),
            label: l10n.tabBookings,
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline),
            selectedIcon: const Icon(Icons.person),
            label: l10n.tabProfile,
          ),
        ],
      ),
    );
  }
}
