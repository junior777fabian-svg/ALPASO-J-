import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// El promedio de un hostal: "★ 4.6 (12)". Se lee "4.6 de 5 estrellas, 12
/// calificaciones" (parte 9G).
class RatingBadge extends StatelessWidget {
  const RatingBadge({
    required this.average,
    required this.count,
    this.size = 14,
    super.key,
  });

  final double average;
  final int count;
  final double size;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = average.toStringAsFixed(1);
    return Semantics(
      label: l10n.ratingSemantics(value, count),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: size + 4, color: AppColors.gold),
          const SizedBox(width: 2),
          Text(
            value,
            style: theme.textTheme.labelLarge?.copyWith(
              fontSize: size,
              fontWeight: FontWeight.w700,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(width: 4),
          Text('($count)', style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Las estrellas fijas de una calificación.
class StarRow extends StatelessWidget {
  const StarRow({required this.rating, this.size = 16, super.key});

  final int rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: AppLocalizations.of(context).reviewStars(rating),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            Icon(
              i <= rating ? Icons.star_rounded : Icons.star_outline_rounded,
              size: size,
              color: i <= rating ? AppColors.gold : AppColors.muted,
            ),
        ],
      ),
    );
  }
}

/// Para elegir de 1 a 5 estrellas. Cada una es un botón de 48 px con su
/// nombre ("4 estrellas"); la elegida crece un poco.
class StarPicker extends StatelessWidget {
  const StarPicker({required this.value, required this.onChanged, super.key});

  /// 0 mientras no se elige.
  final int value;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final still = reduceMotion(context);
    return Wrap(
      alignment: WrapAlignment.center,
      children: [
        for (var i = 1; i <= 5; i++)
          IconButton(
            key: Key('review-star-$i'),
            tooltip: l10n.reviewStars(i),
            isSelected: i == value,
            onPressed: onChanged == null ? null : () => onChanged!(i),
            icon: AnimatedScale(
              scale: i <= value ? 1.12 : 1,
              duration: still
                  ? Duration.zero
                  : Duration(milliseconds: 160 + 40 * i),
              curve: Curves.easeOutBack,
              child: Icon(
                i <= value ? Icons.star_rounded : Icons.star_outline_rounded,
                size: 36,
                color: i <= value ? AppColors.gold : AppColors.muted,
              ),
            ),
          ),
      ],
    );
  }
}
