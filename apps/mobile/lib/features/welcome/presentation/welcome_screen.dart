import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/welcome/data/age_gate.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C1. Bienvenida: qué es Al Paso y la confirmación de tener 18 años o más.
/// Aparece la primera vez que se abre la app en un teléfono (parte 8F).
class WelcomeScreen extends ConsumerStatefulWidget {
  const WelcomeScreen({super.key});

  @override
  ConsumerState<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends ConsumerState<WelcomeScreen> {
  bool _minor = false;

  Future<void> _accept() async {
    await ref.read(ageAcceptedProvider.notifier).accept();
    if (mounted) context.go(AppRoutes.explore);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.bed_outlined,
                    size: 72,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    l10n.appTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    l10n.welcomeTagline,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  for (final (icon, text) in [
                    (Icons.map_outlined, l10n.welcomePoint1),
                    (Icons.photo_library_outlined, l10n.welcomePoint2),
                    (Icons.qr_code_2, l10n.welcomePoint3),
                  ])
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(icon, color: theme.colorScheme.primary),
                      title: Text(text),
                    ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    l10n.welcomeAdultNotice,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  if (_minor)
                    Card(
                      key: const Key('welcome-minor'),
                      color: theme.colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        child: Text(
                          l10n.welcomeMinorBody,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    FilledButton(
                      key: const Key('welcome-adult'),
                      onPressed: _accept,
                      child: Text(l10n.welcomeAdultAction),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    TextButton(
                      key: const Key('welcome-minor-action'),
                      onPressed: () => setState(() => _minor = true),
                      child: Text(l10n.welcomeMinorAction),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
