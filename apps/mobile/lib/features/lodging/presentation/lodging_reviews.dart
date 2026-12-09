import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/rating_stars.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/domain/search.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Parte 9G. El promedio y los comentarios de un hostal, sin autor: las
/// estrellas, el texto y el mes. El servidor los entrega desde 3
/// calificaciones, para que una sola no decida y nadie adivine quién
/// escribió.
class LodgingReviewsSection extends ConsumerWidget {
  const LodgingReviewsSection({
    required this.lodgingId,
    required this.average,
    required this.count,
    super.key,
  });

  final String lodgingId;
  final double? average;
  final int count;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final reviews = average == null
        ? const <LodgingReview>[]
        : ref.watch(lodgingReviewsProvider(lodgingId)).value ?? const [];
    final month = DateFormat('MMMM y', 'es');

    return Column(
      key: const Key('lodging-reviews'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reviewsTitle, style: theme.textTheme.headlineSmall),
        const SizedBox(height: AppSpacing.xs),
        if (average case final double value)
          RatingBadge(average: value, count: count, size: 18)
        else
          Text(l10n.reviewsTooFew(count), style: theme.textTheme.bodySmall),
        for (final (i, review) in reviews.indexed) ...[
          const SizedBox(height: AppSpacing.sm),
          Entrance(
            index: i,
            child: Card(
              key: Key('lodging-review-$i'),
              // Todas al ancho de la pantalla, no al de su texto.
              margin: EdgeInsets.zero,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.xs,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StarRow(rating: review.rating),
                        Text(
                          month.format(review.month),
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(review.comment),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
