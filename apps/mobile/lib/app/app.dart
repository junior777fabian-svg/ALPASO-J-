import 'package:alpaso/app/providers.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/features/app_status/presentation/update_required_screen.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

class AlPasoApp extends ConsumerWidget {
  const AlPasoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark,
      locale: const Locale('es'),
      supportedLocales: AppLocalizations.supportedLocales,
      // Desde Flutter 3.50 los textos de Material en español vienen de
      // material_ui. La lista que genera gen-l10n todavía apunta a las clases
      // anteriores, por eso no se usa AppLocalizations.localizationsDelegates.
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      routerConfig: router,
      // "Actualiza Al Paso" tapa todo si el servidor ya no acepta esta
      // versión (parte 9E).
      builder: (context, child) =>
          AppStatusGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
