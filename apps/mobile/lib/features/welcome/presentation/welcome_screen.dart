import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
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
      body: GoldGlow(
        strength: 0.2,
        alignment: const Alignment(0, -1.1),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.xl,
                AppSpacing.lg,
                AppSpacing.lg,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Center(child: BrandMark(size: 132)),
                    const SizedBox(height: AppSpacing.lg),
                    Entrance(
                      index: 2,
                      child: Text(
                        l10n.appTitle,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.displayMedium,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Entrance(
                      index: 3,
                      child: Text(
                        l10n.welcomeTagline,
                        textAlign: TextAlign.center,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    for (final (i, (icon, text)) in [
                      (Icons.near_me_outlined, l10n.welcomePoint1),
                      (Icons.photo_library_outlined, l10n.welcomePoint2),
                      (Icons.qr_code_2, l10n.welcomePoint3),
                    ].indexed)
                      Entrance(
                        index: 4 + i,
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.md),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.primary.withValues(
                                    alpha: 0.12,
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusSm,
                                  ),
                                ),
                                child: Icon(
                                  icon,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Text(
                                  text,
                                  style: theme.textTheme.bodyLarge,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      l10n.welcomeAdultNotice,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    AnimatedSwitcher(
                      duration: AppTheme.medium,
                      child: _minor
                          ? Card(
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
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Pressable(
                                  child: FilledButton(
                                    key: const Key('welcome-adult'),
                                    onPressed: _accept,
                                    child: Text(l10n.welcomeAdultAction),
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.sm),
                                TextButton(
                                  key: const Key('welcome-minor-action'),
                                  onPressed: () =>
                                      setState(() => _minor = true),
                                  child: Text(l10n.welcomeMinorAction),
                                ),
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
