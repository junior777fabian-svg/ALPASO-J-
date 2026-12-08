import 'package:alpaso/app/providers.dart';
import 'package:alpaso/core/links/external_links.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Documentos legales (C7): términos, privacidad y Libro de Reclamaciones,
/// en las páginas de apps/site. Se ven con o sin sesión. Las tiendas exigen
/// poder abrir la política de privacidad desde la app (parte 8C).
class LegalLinks extends ConsumerWidget {
  const LegalLinks({super.key});

  static const pages = {
    'terminos.html': Icons.description_outlined,
    'privacidad.html': Icons.privacy_tip_outlined,
    'libro-de-reclamaciones.html': Icons.menu_book_outlined,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final l10n = AppLocalizations.of(context);
    // Las licencias de las fuentes y paquetes viajan en la app: se ven
    // aunque no haya sitio web.
    final licenses = ListTile(
      key: const Key('legal-licenses'),
      leading: const Icon(Icons.copyright_outlined),
      title: Text(l10n.legalLicenses),
      onTap: () =>
          showLicensePage(context: context, applicationName: l10n.appTitle),
    );
    if (!config.hasSite) return licenses;
    final titles = {
      'terminos.html': l10n.legalTerms,
      'privacidad.html': l10n.legalPrivacy,
      'libro-de-reclamaciones.html': l10n.legalComplaints,
    };
    return Column(
      key: const Key('legal-links'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final page in pages.keys)
          ListTile(
            key: Key('legal-$page'),
            leading: Icon(pages[page]),
            title: Text(titles[page]!),
            trailing: const Icon(Icons.open_in_new, size: 18),
            onTap: () => ref.read(linkOpenerProvider)(config.sitePage(page)),
          ),
        licenses,
      ],
    );
  }
}

/// En Ayuda: para un reclamo formal, el Libro de Reclamaciones.
class LegalComplaintsLink extends ConsumerWidget {
  const LegalComplaintsLink({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    if (!config.hasSite) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context);
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key('support-complaints-book'),
        style: TextButton.styleFrom(minimumSize: const Size(0, 48)),
        icon: const Icon(Icons.menu_book_outlined),
        label: Text(l10n.legalComplaintsFromHelp),
        onPressed: () => ref.read(linkOpenerProvider)(
          config.sitePage('libro-de-reclamaciones.html'),
        ),
      ),
    );
  }
}
