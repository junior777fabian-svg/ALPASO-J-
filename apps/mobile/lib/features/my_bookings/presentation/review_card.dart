import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/widgets/rating_stars.dart';
import 'package:alpaso/features/auth/presentation/auth_form_widgets.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Parte 9G. Calificar la estadía, desde la salida y hasta 14 días después.
/// Es anónima: el hostal y el público ven las estrellas, el comentario y el
/// mes, nunca quién la escribió. En ese plazo se puede cambiar.
class ReviewCard extends ConsumerStatefulWidget {
  const ReviewCard({required this.booking, super.key});

  final Booking booking;

  @override
  ConsumerState<ReviewCard> createState() => _ReviewCardState();
}

class _ReviewCardState extends ConsumerState<ReviewCard> {
  late int _rating = widget.booking.review?.rating ?? 0;
  late final _comment = TextEditingController(
    text: widget.booking.review?.comment ?? '',
  );
  late bool _editing = widget.booking.review == null;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _rating == 0) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(bookingRepositoryProvider)!
          .submitReview(
            bookingId: widget.booking.id,
            rating: _rating,
            comment: _comment.text,
          );
      messenger.showSnackBar(SnackBar(content: Text(l10n.reviewThanks)));
      if (!mounted) return;
      setState(() => _editing = false);
      ref.invalidate(bookingProvider(widget.booking.id));
      ref.invalidate(myBookingsProvider);
    } on Object catch (error) {
      if (mounted) setState(() => _error = bookingFailureMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = ref.read(clockProvider)();
    final canChange = widget.booking.canReview(now);

    if (!_editing) {
      final hidden = widget.booking.review?.isHidden ?? false;
      final comment = _comment.text.trim();
      return Card(
        key: const Key('review-done'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(l10n.reviewYours, style: theme.textTheme.titleMedium),
                  if (canChange)
                    TextButton(
                      key: const Key('review-edit'),
                      onPressed: () => setState(() => _editing = true),
                      child: Text(l10n.reviewEdit),
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              StarRow(rating: _rating, size: 24),
              if (comment.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  comment,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.xs),
              Text(
                hidden ? l10n.reviewHidden : l10n.reviewAnonymous,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: hidden ? theme.colorScheme.error : null,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final words = [
      l10n.reviewWord1,
      l10n.reviewWord2,
      l10n.reviewWord3,
      l10n.reviewWord4,
      l10n.reviewWord5,
    ];
    return Card(
      key: const Key('review-card'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.reviewTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              l10n.reviewHelp(
                DateFormat('d MMM', 'es').format(widget.booking.reviewDeadline),
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: AppSpacing.sm),
            StarPicker(
              value: _rating,
              onChanged: _busy ? null : (v) => setState(() => _rating = v),
            ),
            // El nombre de la nota, para confirmar lo elegido.
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _rating == 0 ? '' : words[_rating - 1],
                key: ValueKey(_rating),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            TextField(
              key: const Key('review-comment'),
              controller: _comment,
              enabled: !_busy,
              maxLength: 500,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: l10n.reviewCommentLabel,
                helperText: l10n.reviewCommentHelp,
                helperMaxLines: 3,
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: AppSpacing.sm),
              FormErrorBox(message: _error!),
            ],
            const SizedBox(height: AppSpacing.sm),
            FilledButton(
              key: const Key('review-submit'),
              onPressed: _rating == 0 || _busy ? null : _submit,
              child: Text(l10n.reviewSubmit),
            ),
          ],
        ),
      ),
    );
  }
}
