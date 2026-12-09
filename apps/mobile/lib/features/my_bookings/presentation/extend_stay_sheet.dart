import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/design/widgets/adaptive_list_tile.dart';
import 'package:alpaso/features/auth/presentation/auth_form_widgets.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/domain/booking_failure.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Abre la hoja para agregar horas a una estadía en curso (parte 9D).
Future<void> showExtendStaySheet(BuildContext context, String bookingId) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ExtendStaySheet(bookingId: bookingId),
    );

/// Los bloques más largos del mismo cuarto, con lo que falta pagar. El
/// servidor calcula el precio y retiene el tiempo mientras se paga.
class ExtendStaySheet extends ConsumerStatefulWidget {
  const ExtendStaySheet({required this.bookingId, super.key});

  final String bookingId;

  @override
  ConsumerState<ExtendStaySheet> createState() => _ExtendStaySheetState();
}

class _ExtendStaySheetState extends ConsumerState<ExtendStaySheet> {
  int? _busyBlock;
  String? _error;

  String _message(AppLocalizations l10n, Object error) {
    final reason = error is BookingFailure ? error.reason : null;
    return switch (reason) {
      BookingFailureReason.noRoomAvailable => l10n.extendErrorTaken,
      BookingFailureReason.lodgingPaused => l10n.extendErrorPaused,
      BookingFailureReason.invalidStatus => l10n.extendErrorEnded,
      _ => bookingFailureMessage(l10n, error),
    };
  }

  Future<void> _choose(ExtensionOption option) async {
    final l10n = AppLocalizations.of(context);
    setState(() {
      _busyBlock = option.blockHours;
      _error = null;
    });
    try {
      final extensionId = await ref
          .read(bookingRepositoryProvider)!
          .requestExtension(
            bookingId: widget.bookingId,
            blockHours: option.blockHours,
            idempotencyKey: newIdempotencyKey(),
          );
      if (!mounted) return;
      final router = GoRouter.of(context);
      Navigator.of(context).pop();
      await router.push(
        AppRoutes.extensionPayment(widget.bookingId, extensionId),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() => _error = _message(l10n, error));
      // Lo que estaba libre puede haber cambiado.
      ref.invalidate(extensionOptionsProvider(widget.bookingId));
    } finally {
      if (mounted) setState(() => _busyBlock = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final options = ref.watch(extensionOptionsProvider(widget.bookingId));

    // Con letra grande la hoja puede ser más alta que la pantalla.
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.md,
        ),
        child: Column(
          key: const Key('extend-sheet'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.extendTitle, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(l10n.extendIntro, style: theme.textTheme.bodyMedium),
            const SizedBox(height: AppSpacing.md),
            if (_error != null) ...[
              FormErrorBox(message: _error!),
              const SizedBox(height: AppSpacing.sm),
            ],
            switch (options) {
              AsyncData(value: final list) when list.isEmpty => Text(
                l10n.extendNone,
                key: const Key('extend-none'),
              ),
              AsyncData(value: final list) => Column(
                children: [
                  for (final option in list)
                    _OptionTile(
                      option: option,
                      busy: _busyBlock == option.blockHours,
                      enabled: _busyBlock == null && option.isAvailable,
                      onTap: () => _choose(option),
                    ),
                ],
              ),
              AsyncError(:final error) => Text(
                _message(l10n, error),
                key: const Key('extend-error'),
              ),
              _ => const Padding(
                padding: EdgeInsets.symmetric(vertical: AppSpacing.md),
                child: SkeletonList(count: 2),
              ),
            },
          ],
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.busy,
    required this.enabled,
    required this.onTap,
  });

  final ExtensionOption option;
  final bool busy;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final time = DateFormat.Hm().format(option.departure);
    return AdaptiveListTile(
      key: Key('extend-${option.blockHours}'),
      contentPadding: EdgeInsets.zero,
      enabled: enabled,
      leading: busy
          ? const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.more_time),
      title: Text(l10n.extendOption(option.extraHours, time)),
      subtitle: Text(
        option.isAvailable
            ? l10n.extendOptionTotal(option.blockHours)
            : l10n.extendOptionTaken,
      ),
      trailing: option.isAvailable
          ? Text(
              '+${formatSoles(option.priceCents)}',
              style: AppTheme.price(context, size: 16),
            )
          : null,
      onTap: onTap,
    );
  }
}
