import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:material_ui/material_ui.dart';

/// Mensaje centrado para una pantalla que todavía no tiene contenido.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    required this.body,
    this.action,
    this.compact = false,
    super.key,
  });

  /// Más chico, para un panel (el del mapa) y no una pantalla entera.
  final bool compact;

  final IconData icon;
  final String title;
  final String body;

  /// Botón opcional debajo del texto.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final circle = compact ? 52.0 : 96.0;

    return Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(compact ? AppSpacing.md : AppSpacing.lg),
        child: Entrance(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // El ícono en un círculo con un halo dorado suave.
              Container(
                width: circle,
                height: circle,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      theme.colorScheme.primary.withValues(alpha: 0.22),
                      theme.colorScheme.primary.withValues(alpha: 0.04),
                    ],
                  ),
                  border: Border.all(
                    color: theme.colorScheme.primary.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  icon,
                  size: circle * 0.45,
                  color: theme.colorScheme.primary,
                ),
              ),
              SizedBox(height: compact ? AppSpacing.sm : AppSpacing.lg),
              Text(
                title,
                style: compact
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.headlineSmall,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                body,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              if (action != null) ...[
                SizedBox(height: compact ? AppSpacing.md : AppSpacing.lg),
                action!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
