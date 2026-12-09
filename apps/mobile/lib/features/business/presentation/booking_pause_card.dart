import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/business/data/business_providers.dart';
import 'package:alpaso/features/business/presentation/business_messages.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// N4. Dejar de recibir reservas por un rato o hasta volver a abrir
/// (parte 9C). Está en la ficha del hostal y en Recepción; lo pueden usar el
/// dueño y los recepcionistas. Las reservas ya pagadas no cambian.
class BookingPauseCard extends ConsumerStatefulWidget {
  const BookingPauseCard({required this.lodgingId, super.key});

  final String lodgingId;

  @override
  ConsumerState<BookingPauseCard> createState() => _BookingPauseCardState();
}

class _BookingPauseCardState extends ConsumerState<BookingPauseCard> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
      ref.invalidate(lodgingProvider(widget.lodgingId));
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            businessFailureMessage(AppLocalizations.of(context), error),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pause() async {
    final l10n = AppLocalizations.of(context);
    // Nulo: hasta volver a abrir. El registro (minutos,) distingue "no
    // eligió nada" de "eligió sin hora".
    final choice = await showModalBottomSheet<(int?,)>(
      context: context,
      isScrollControlled: true,
      // Con letra grande la hoja puede ser más alta que la pantalla.
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  0,
                  AppSpacing.lg,
                  AppSpacing.sm,
                ),
                child: Text(
                  l10n.pauseSheetTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              ListTile(
                key: const Key('pause-60'),
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.pauseForHours(1)),
                onTap: () => Navigator.of(context).pop((60,)),
              ),
              ListTile(
                key: const Key('pause-180'),
                leading: const Icon(Icons.timer_outlined),
                title: Text(l10n.pauseForHours(3)),
                onTap: () => Navigator.of(context).pop((180,)),
              ),
              ListTile(
                key: const Key('pause-open-ended'),
                leading: const Icon(Icons.do_not_disturb_on_outlined),
                title: Text(l10n.pauseUntilReopen),
                onTap: () => Navigator.of(context).pop((null,)),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ),
        ),
      ),
    );
    if (choice == null || !mounted) return;
    await _run(
      () => ref
          .read(businessRepositoryProvider)!
          .pauseBookings(widget.lodgingId, minutes: choice.$1),
    );
  }

  Future<void> _resume() => _run(
    () =>
        ref.read(businessRepositoryProvider)!.resumeBookings(widget.lodgingId),
  );

  @override
  Widget build(BuildContext context) {
    final lodging = ref.watch(lodgingProvider(widget.lodgingId)).value;
    // Sin datos del hostal no se muestra: Recepción sigue funcionando.
    if (lodging == null) return const SizedBox.shrink();

    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final pause = lodging.pause;
    final paused = pause.isActive(ref.read(clockProvider)());
    final until = pause.pausedUntil;
    final color = paused ? AppColors.goldLight : AppColors.success;

    return Card(
      key: const Key('booking-pause-card'),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(
                  paused ? Icons.pause_circle_outline : Icons.circle,
                  size: paused ? 24 : 12,
                  color: color,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    !paused
                        ? l10n.pauseOpenTitle
                        : until == null
                        ? l10n.pausedOpenEnded
                        : l10n.pausedUntil(DateFormat.Hm().format(until)),
                    key: const Key('booking-pause-title'),
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              paused ? l10n.pausedHelp : l10n.pauseOpenHelp,
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            if (paused)
              FilledButton(
                key: const Key('booking-resume'),
                onPressed: _busy ? null : _resume,
                child: Text(l10n.pauseResumeAction),
              )
            else
              OutlinedButton.icon(
                key: const Key('booking-pause'),
                onPressed: _busy ? null : _pause,
                icon: const Icon(Icons.pause),
                label: Text(l10n.pauseAction),
              ),
          ],
        ),
      ),
    );
  }
}
