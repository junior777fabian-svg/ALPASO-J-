import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/connection/data/connection_monitor.dart';
import 'package:alpaso/features/connection/domain/network_failure.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Pantalla de error común para lo que no se pudo cargar (parte 9E).
///
/// Si falta conexión muestra "Sin conexión", avisa al monitor de conexión y
/// vuelve a cargar sola cuando el servidor responde. Si es otro error,
/// muestra [title] y [message]. En los dos casos, con [onRetry] hay un botón
/// para reintentar.
class AppErrorView extends ConsumerStatefulWidget {
  const AppErrorView({
    required this.error,
    required this.title,
    required this.message,
    this.onRetry,
    this.compact = false,
    super.key,
  });

  final Object error;
  final String title;
  final String message;
  final VoidCallback? onRetry;

  /// Más chico, para un panel y no una pantalla entera.
  final bool compact;

  @override
  ConsumerState<AppErrorView> createState() => _AppErrorViewState();
}

class _AppErrorViewState extends ConsumerState<AppErrorView> {
  bool get _offline => isNetworkFailure(widget.error);

  @override
  void initState() {
    super.initState();
    _reportIfOffline();
  }

  @override
  void didUpdateWidget(AppErrorView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!identical(oldWidget.error, widget.error)) _reportIfOffline();
  }

  void _reportIfOffline() {
    if (!_offline) return;
    // Otro proveedor no se cambia mientras se construye la pantalla.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(connectionProvider.notifier).reportOffline();
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    ref.listen(connectionProvider, (previous, next) {
      if (_offline &&
          previous == ConnectionStatus.offline &&
          next == ConnectionStatus.online) {
        widget.onRetry?.call();
      }
    });
    final retry = widget.onRetry;

    return EmptyState(
      key: Key(_offline ? 'error-offline' : 'error-other'),
      compact: widget.compact,
      icon: _offline ? Icons.wifi_off_rounded : Icons.error_outline,
      title: _offline ? l10n.connectionOfflineTitle : widget.title,
      body: _offline ? l10n.connectionOfflineBody : widget.message,
      action: retry == null
          ? null
          : FilledButton(
              key: const Key('error-retry'),
              onPressed: () {
                retry();
                // El botón también pregunta por la conexión, sin esperar.
                ref.read(connectionProvider.notifier).retryNow();
              },
              child: Text(l10n.profileRetryAction),
            ),
    );
  }
}
