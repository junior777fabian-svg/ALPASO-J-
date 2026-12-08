import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/widgets/brand_mark.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/core/format/money.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/design/widgets/adaptive_list_tile.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/auth/presentation/auth_form_widgets.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/booking/data/booking_repository.dart';
import 'package:alpaso/features/booking/domain/booking.dart';
import 'package:alpaso/features/booking/presentation/booking_messages.dart';
import 'package:alpaso/features/explore/data/explore_providers.dart';
import 'package:alpaso/features/explore/presentation/explore_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/design/widgets/sized_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C5. Resumen de la reserva, extras y total del servidor. Al confirmar se
/// crea la reserva con el cuarto retenido y se abre el pago.
class BookingScreen extends ConsumerStatefulWidget {
  const BookingScreen({
    required this.lodgingId,
    required this.roomTypeId,
    super.key,
  });

  final String lodgingId;
  final String roomTypeId;

  @override
  ConsumerState<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends ConsumerState<BookingScreen> {
  /// Una clave por intento: reintentar no crea otra reserva.
  final _idempotencyKey = newIdempotencyKey();
  final _items = <String, int>{};

  /// Nula si la llegada es "ahora": se calcula al cotizar y al confirmar,
  /// para que esperar en esta pantalla no deje la llegada en el pasado.
  late final DateTime? _chosenArrival;
  late final int _hours;
  Future<Quote>? _quote;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final query = ref.read(searchQueryProvider);
    _chosenArrival = query.arrival;
    _hours = query.blockHours;
    _refreshQuote();
  }

  DateTime get _arrival => _chosenArrival ?? ref.read(clockProvider)();

  void _refreshQuote() {
    final repository = ref.read(bookingRepositoryProvider);
    if (repository == null) return;
    setState(() {
      _quote = repository.quote(
        roomTypeId: widget.roomTypeId,
        arrival: _arrival,
        blockHours: _hours,
        items: Map.of(_items),
      );
    });
  }

  void _change(String productId, int delta) {
    final next = ((_items[productId] ?? 0) + delta).clamp(0, 10);
    if (next == 0) {
      _items.remove(productId);
    } else {
      _items[productId] = next;
    }
    _refreshQuote();
  }

  Future<void> _confirm() async {
    final repository = ref.read(bookingRepositoryProvider);
    if (_busy || repository == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await repository.create(
        roomTypeId: widget.roomTypeId,
        arrival: _arrival,
        blockHours: _hours,
        items: Map.of(_items),
        idempotencyKey: _idempotencyKey,
      );
      ref.invalidate(myBookingsProvider);
      if (mounted) {
        context.pushReplacement(AppRoutes.payment(created.bookingId));
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () =>
            _error = bookingFailureMessage(AppLocalizations.of(context), error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(authUserProvider).value;
    final now = ref.read(clockProvider)();

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: Text(l10n.bookingTitle)),
        body: EmptyState(
          icon: Icons.lock_outline,
          title: l10n.bookingSignInTitle,
          body: l10n.bookingSignInBody,
          action: FilledButton(
            onPressed: () => context.push(AppRoutes.signIn),
            child: Text(l10n.profileSignInAction),
          ),
        ),
      );
    }

    final offer = ref
        .watch(lodgingOfferProvider(widget.lodgingId))
        .value
        ?.where((t) => t.roomTypeId == widget.roomTypeId)
        .firstOrNull;
    final lodging = ref.watch(publicLodgingProvider(widget.lodgingId)).value;
    final menu = ref.watch(menuProvider(widget.lodgingId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.bookingTitle)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  leading: const BrandMark(size: 40, animate: false),
                  title: Text(
                    lodging?.name ?? '',
                    style: theme.textTheme.titleLarge,
                  ),
                  subtitle: Text(
                    [
                      offer?.name ?? '',
                      l10n.offerFor(
                        _hours,
                        formatArrival(
                          l10n,
                          ref.read(searchQueryProvider).arrival,
                          now,
                        ),
                      ),
                    ].join('\n'),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.bookingExtrasTitle,
                style: theme.textTheme.headlineSmall,
              ),
              Text(l10n.bookingExtrasHelp, style: theme.textTheme.bodySmall),
              switch (menu) {
                AsyncData(value: final List<MenuItem> items)
                    when items.isEmpty =>
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.sm,
                    ),
                    child: Text(l10n.bookingNoExtras),
                  ),
                AsyncData(value: final List<MenuItem> items) => Column(
                  children: [
                    for (final item in items)
                      AdaptiveListTile(
                        key: Key('extra-${item.productId}'),
                        contentPadding: EdgeInsets.zero,
                        leading: item.photoUrl == null
                            ? null
                            : ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  item.photoUrl!,
                                  key: Key('extra-photo-${item.productId}'),
                                  width: 48,
                                  height: 48,
                                  fit: BoxFit.cover,
                                  cacheWidth: decodeWidth(context, 48),
                                  semanticLabel: item.name,
                                  errorBuilder: (context, error, stack) =>
                                      const SizedBox(width: 48, height: 48),
                                ),
                              ),
                        title: Text(item.name),
                        subtitle: Text(formatSoles(item.priceCents)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: l10n.bookingLess(item.name),
                              icon: const Icon(Icons.remove_circle_outline),
                              onPressed: (_items[item.productId] ?? 0) == 0
                                  ? null
                                  : () => _change(item.productId, -1),
                            ),
                            SwapText(
                              '${_items[item.productId] ?? 0}',
                              style: AppTheme.price(
                                context,
                                size: 16,
                              ).copyWith(color: theme.colorScheme.onSurface),
                            ),
                            IconButton(
                              tooltip: l10n.bookingMore(item.name),
                              icon: const Icon(Icons.add_circle_outline),
                              onPressed: (_items[item.productId] ?? 0) >= 10
                                  ? null
                                  : () => _change(item.productId, 1),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                AsyncError() => Text(l10n.authErrorNetwork),
                _ => const LinearProgressIndicator(),
              },
              const SizedBox(height: AppSpacing.md),
              FutureBuilder<Quote>(
                future: _quote,
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return FormErrorBox(
                      message: bookingFailureMessage(l10n, snapshot.error!),
                    );
                  }
                  final quote = snapshot.data;
                  if (quote == null) return const LinearProgressIndicator();
                  return Card(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppTheme.radiusLg),
                      side: BorderSide(
                        color: AppColors.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Column(
                        // Con letra grande, las líneas alineadas a la
                        // izquierda y no centradas (reporte local 7A-7B).
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _Line(
                            l10n.bookingRoomLine(_hours),
                            quote.roomPriceCents,
                          ),
                          for (final line in quote.lines)
                            _Line(
                              '${line.quantity} × ${line.name}',
                              line.subtotalCents,
                            ),
                          const Divider(),
                          _Line(
                            l10n.bookingTotal,
                            quote.totalCents,
                            key: const Key('booking-total'),
                            bold: true,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(l10n.bookingHoldHelp, style: theme.textTheme.bodySmall),
              Text(l10n.bookingIdHelp, style: theme.textTheme.bodySmall),
              const SizedBox(height: AppSpacing.md),
              if (_error != null) ...[
                FormErrorBox(message: _error!),
                const SizedBox(height: AppSpacing.md),
              ],
              if (ref.watch(myProfileProvider).value?.isPhoneVerified ?? true)
                Pressable(
                  child: SubmitButton(
                    label: l10n.bookingConfirmAction,
                    busy: _busy,
                    onPressed: _confirm,
                  ),
                )
              else ...[
                Text(l10n.bookingPhoneNeeded),
                const SizedBox(height: AppSpacing.sm),
                FilledButton(
                  key: const Key('booking-verify-phone'),
                  onPressed: () => context.push(AppRoutes.verifyPhone),
                  child: Text(l10n.phoneVerifyShort),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.cents, {this.bold = false, super.key});

  final String label;
  final int cents;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = bold
        ? theme.textTheme.titleMedium
        : theme.textTheme.bodyMedium;
    // El total, grande y en oro; las demás líneas, discretas.
    final amount = bold
        ? AppTheme.price(context, size: 22)
        : AppTheme.price(
            context,
            size: 15,
          ).copyWith(color: theme.colorScheme.onSurface);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: bold ? AppSpacing.xs : 2),
      // Con letra grande, el monto baja debajo de la etiqueta.
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.sm,
        children: [
          Text(label, style: style),
          Text(formatSoles(cents), style: amount),
        ],
      ),
    );
  }
}
