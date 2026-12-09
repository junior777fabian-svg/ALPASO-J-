import 'package:alpaso/core/links/external_links.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/app_status/data/app_status_repository.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// Tapa la app cuando el servidor ya no acepta esta versión (parte 9E).
/// Se vuelve a consultar cada vez que la app vuelve al frente.
class AppStatusGate extends ConsumerStatefulWidget {
  const AppStatusGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppStatusGate> createState() => _AppStatusGateState();
}

class _AppStatusGateState extends ConsumerState<AppStatusGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) ref.invalidate(appStatusProvider);
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(appStatusProvider).value;
    if (status != null && status.mustUpdate) {
      return UpdateRequiredScreen(status: status);
    }
    return widget.child;
  }
}

class UpdateRequiredScreen extends ConsumerWidget {
  const UpdateRequiredScreen({required this.status, super.key});

  final AppStatus status;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final url = Uri.tryParse(status.updateUrl);
    final canOpen =
        url != null &&
        (url.scheme == 'https' || url.scheme == 'http') &&
        url.host.isNotEmpty;

    return Scaffold(
      key: const Key('update-required'),
      body: SafeArea(
        child: EmptyState(
          icon: Icons.system_update_alt_rounded,
          title: l10n.updateRequiredTitle,
          body:
              '${l10n.updateRequiredBody}\n\n'
              '${l10n.updateRequiredVersions(status.currentBuild, status.minBuild)}',
          action: canOpen
              ? FilledButton.icon(
                  key: const Key('update-download'),
                  onPressed: () => ref.read(linkOpenerProvider)(url),
                  icon: const Icon(Icons.download_rounded),
                  label: Text(l10n.updateRequiredAction),
                )
              : Text(
                  l10n.updateRequiredAsk,
                  key: const Key('update-ask'),
                  textAlign: TextAlign.center,
                ),
        ),
      ),
    );
  }
}
