import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Color de cada estado: oro lo que viene, verde lo que está en curso, gris
/// lo que terminó y rojo lo que no se usó.
Color bookingStatusColor(BookingStatus status) => switch (status) {
  BookingStatus.pendingPayment => AppColors.goldLight,
  BookingStatus.confirmed => AppColors.gold,
  BookingStatus.checkedIn => AppColors.success,
  BookingStatus.completed => AppColors.muted,
  BookingStatus.cancelled ||
  BookingStatus.expired ||
  BookingStatus.noShow => const Color(0xFFFF8A80),
};

/// El estado de una reserva en una etiqueta con su color y un punto.
class BookingStatusPill extends StatelessWidget {
  const BookingStatusPill({required this.status, this.textKey, super.key});

  final BookingStatus status;
  final Key? textKey;

  @override
  Widget build(BuildContext context) {
    final color = bookingStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              bookingStatusLabel(AppLocalizations.of(context), status),
              key: textKey,
              style: Theme.of(context).textTheme.labelMedium
                  ?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}
