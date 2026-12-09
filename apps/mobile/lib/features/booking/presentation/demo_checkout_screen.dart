import 'dart:async';

import 'package:alpaso/app/providers.dart';
import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/auth/presentation/auth_form_widgets.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/notifications/data/notifications_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Pago de una reserva. Con el conector demo muestra la pasarela de prueba,
/// rotulada: aprobar o rechazar. Solo el servidor confirma la reserva.
/// Con [extensionId], paga las horas agregadas a la estadía (parte 9D).
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({required this.bookingId, this.extensionId, super.key});

  final String bookingId;
  final String? extensionId;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  Future<PaymentSession>? _session;
  Timer? _ticker;
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    _start();
    // Solo redibuja la cuenta regresiva.
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  void _start() {
    setState(() {
      _message = null;
      final repository = ref.read(bookingRepositoryProvider)!;
      _session = switch (widget.extensionId) {
        final String extensionId => repository.startExtensionPayment(
          extensionId,
        ),
        _ => repository.startPayment(widget.bookingId),
      };
    });
  }

  Future<void> _complete(
    PaymentSession session, {
    required bool approved,
  }) async {
    final l10n = AppLocalizations.of(context);
    setState(() => _busy = true);
    try {
      final result = await ref
          .read(bookingRepositoryProvider)!
          .completeDemoPayment(session.paymentId, approved: approved);
      ref
        ..invalidate(myBookingsProvider)
        ..invalidate(bookingProvider(widget.bookingId))
        // El servidor ya dejó el aviso: la campana lo muestra al instante.
        ..invalidate(unreadNotificationsProvider)
        ..invalidate(notificationsProvider);
      if (!mounted) return;
      switch (result) {
        case 'paid':
          context.go(AppRoutes.bookingDetail(widget.bookingId));
        case 'refunded':
          setState(
            () => _message = widget.extensionId == null
                ? l10n.paymentLateRefunded
                : l10n.extendLateRefunded,
          );
        default:
          setState(() => _message = l10n.paymentRejected);
      }
    } on Object catch (error) {
      if (mounted) {
        setState(() => _message = bookingFailureMessage(l10n, error));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = ref.read(clockProvider)();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.extensionId == null ? l10n.paymentTitle : l10n.extendPayTitle,
        ),
      ),
      body: FutureBuilder<PaymentSession>(
        future: _session,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return EmptyState(
              icon: Icons.error_outline,
              title: l10n.paymentErrorTitle,
              body: bookingFailureMessage(l10n, snapshot.error!),
              action: OutlinedButton(
                onPressed: () => context.go(AppRoutes.bookings),
                child: Text(l10n.paymentGoToBookings),
              ),
            );
          }
          final session = snapshot.data;
          if (session == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Skeleton(height: 180, radius: AppTheme.radiusXl),
              ),
            );
          }
          // La app de tiendas nunca muestra la pasarela demo, aunque el
          // servidor esté mal configurado (parte 7C).
          if (session.isDemo && !ref.read(appConfigProvider).isDemo) {
            return EmptyState(
              key: const Key('demo-gateway-blocked'),
              icon: Icons.block,
              title: l10n.paymentErrorTitle,
              body: l10n.paymentDemoNotAllowed,
              action: OutlinedButton(
                onPressed: () => context.go(AppRoutes.bookings),
                child: Text(l10n.paymentGoToBookings),
              ),
            );
          }
          final remaining = session.holdExpiresAt?.difference(now);
          return SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Sin la palabra "demo" (pedido del dueño, 9 de diciembre de
                // 2026), pero quien paga sabe que no se le cobra nada.
                if (session.isDemo)
                  Row(
                    key: const Key('demo-gateway-label'),
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.info_outline,
                        size: 18,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          l10n.paymentDemoLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                const SizedBox(height: AppSpacing.lg),
                // El monto en una tarjeta oscura con borde y brillo dorados.
                Entrance(
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppTheme.radiusXl),
                      border: Border.all(
                        color: AppColors.gold.withValues(alpha: 0.5),
                      ),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF2A2416), AppColors.charcoalLight],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.gold.withValues(alpha: 0.12),
                          blurRadius: 32,
                          offset: const Offset(0, 12),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const BrandMark(size: 34, animate: false),
                            const Spacer(),
                            Icon(
                              Icons.lock_outline,
                              size: 18,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Text(
                          l10n.paymentAmount,
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          formatSoles(session.amountCents),
                          key: const Key('payment-amount'),
                          style: AppTheme.price(
                            context,
                            size: 44,
                          ).copyWith(color: AppColors.pearl, letterSpacing: -1),
                        ),
                        if (remaining != null && !remaining.isNegative) ...[
                          const SizedBox(height: AppSpacing.xs),
                          Row(
                            children: [
                              Icon(
                                Icons.timer_outlined,
                                size: 16,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Expanded(
                                child: Text(
                                  l10n.paymentHoldRemaining(
                                    formatRemaining(remaining),
                                  ),
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                if (_message != null) ...[
                  FormErrorBox(message: _message!),
                  const SizedBox(height: AppSpacing.md),
                ],
                // Tras un rechazo, el cobro quedó cerrado: se paga con uno nuevo.
                if (session.isDemo && _message != l10n.paymentRejected) ...[
                  Pressable(
                    child: FilledButton(
                      key: const Key('demo-approve'),
                      onPressed: _busy
                          ? null
                          : () => _complete(session, approved: true),
                      child: Text(l10n.paymentDemoApprove),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    key: const Key('demo-reject'),
                    onPressed: _busy
                        ? null
                        : () => _complete(session, approved: false),
                    child: Text(l10n.paymentDemoReject),
                  ),
                ] else if (!session.isDemo)
                  Text(l10n.paymentRealPending, textAlign: TextAlign.center),
                if (_message == l10n.paymentRejected) ...[
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(onPressed: _start, child: Text(l10n.paymentRetry)),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
