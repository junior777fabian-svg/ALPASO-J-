import 'package:alpaso/app/providers.dart';
import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/design/motion/motion.dart';
import 'package:alpaso/app/theme/app_theme.dart';
import 'package:alpaso/app/theme/app_colors.dart';
import 'package:alpaso/design/widgets/empty_state.dart';
import 'package:alpaso/features/booking/data/booking_providers.dart';
import 'package:alpaso/features/app_status/data/app_version.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/auth/domain/app_user.dart';
import 'package:alpaso/features/auth/domain/auth_validators.dart';
import 'package:alpaso/features/auth/presentation/auth_messages.dart';
import 'package:alpaso/features/profile/domain/profile.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:alpaso/features/profile/presentation/legal_links.dart';
import 'package:alpaso/features/connection/presentation/app_error_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C7. La cuenta: entrar o registrarse, ver y cambiar el nombre, confirmar
/// la mayoría de edad, cerrar sesión y pasar al modo negocio.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final config = ref.watch(appConfigProvider);
    final theme = Theme.of(context);
    final user = ref.watch(authUserProvider);
    final version = ref.watch(appVersionProvider).value;
    final footnoteStyle = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final Widget content;
    if (!config.hasServer) {
      content = EmptyState(
        icon: Icons.cloud_off_outlined,
        title: l10n.profileNoServerTitle,
        body: l10n.profileNoServerBody,
        action: const _BusinessModeButton(),
      );
    } else {
      content = switch (user) {
        AsyncData(value: final AppUser user) => _SignedIn(user: user),
        AsyncData() => const _SignedOut(),
        AsyncError(:final error) => AppErrorView(
          error: error,
          title: l10n.profileLoadErrorTitle,
          message: authFailureMessage(l10n, error),
          onRetry: () => ref.invalidate(authUserProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: Column(
        children: [
          Expanded(child: content),
          // Dato de diagnóstico para quien prueba la demo. Un cliente real no
          // tiene por qué verlo, así que en producción no se muestra.
          if (config.isDemo || version != null)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                children: [
                  if (config.isDemo)
                    Text(
                      [
                        l10n.profileEnvironmentDemo,
                        if (config.hasServer)
                          l10n.profileServerConfigured
                        else
                          l10n.profileServerNotConfigured,
                      ].join(' · '),
                      style: footnoteStyle,
                      textAlign: TextAlign.center,
                    ),
                  // La versión sí se ve en todas: es lo primero que se
                  // pregunta cuando alguien reporta un problema.
                  if (version != null)
                    Text(
                      l10n.profileVersion(version),
                      key: const Key('profile-version'),
                      style: footnoteStyle,
                      textAlign: TextAlign.center,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BusinessModeButton extends StatelessWidget {
  const _BusinessModeButton();

  @override
  Widget build(BuildContext context) {
    return OutlinedButton(
      onPressed: () {
        // Los avisos del modo cliente no siguen en el modo negocio.
        ScaffoldMessenger.of(context).clearSnackBars();
        context.go(AppRoutes.business);
      },
      child: Text(AppLocalizations.of(context).profileBusinessModeAction),
    );
  }
}

class _SignedOut extends StatelessWidget {
  const _SignedOut();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return EmptyState(
      icon: Icons.person_outline,
      title: l10n.profileEmptyTitle,
      body: l10n.profileSignedOutBody,
      action: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () => context.push(AppRoutes.signIn),
            child: Text(l10n.profileSignInAction),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton(
            onPressed: () => context.push(AppRoutes.signUp),
            child: Text(l10n.profileSignUpAction),
          ),
          const SizedBox(height: AppSpacing.lg),
          const _BusinessModeButton(),
          const SizedBox(height: AppSpacing.md),
          const LegalLinks(),
        ],
      ),
    );
  }
}

class _SignedIn extends ConsumerStatefulWidget {
  const _SignedIn({required this.user});

  final AppUser user;

  @override
  ConsumerState<_SignedIn> createState() => _SignedInState();
}

class _SignedInState extends ConsumerState<_SignedIn> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authFailureMessage(AppLocalizations.of(context), error),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmAdult() => _run(() async {
    await ref.read(profileRepositoryProvider)!.confirmAdult();
    ref.invalidate(myProfileProvider);
  });

  Future<void> _signOut() => _run(() async {
    // Primero se borran los códigos de ingreso guardados en el teléfono.
    // Después de cerrar la sesión esta parte de la pantalla ya no existe y
    // no podría hacerlo (reporte local 7C).
    await ref.read(bookingRepositoryProvider)?.forgetOfflineCopy();
    ref.invalidate(myBookingsProvider);
    await ref.read(authRepositoryProvider)!.signOut();
  });

  Future<void> _editName(String current) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _EditNameDialog(initial: current),
    );
    if (name == null || name.trim() == current) return;
    await _run(() async {
      await ref.read(profileRepositoryProvider)!.updateFullName(name);
      ref.invalidate(myProfileProvider);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final profile = ref.watch(myProfileProvider);

    return switch (profile) {
      AsyncData(value: final Profile profile) => _details(l10n, profile),
      AsyncError(:final error) => AppErrorView(
        error: error,
        title: l10n.profileLoadErrorTitle,
        message: authFailureMessage(l10n, error),
        onRetry: () => ref.invalidate(myProfileProvider),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _details(AppLocalizations l10n, Profile profile) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Entrance(
          child: _ProfileHeader(
            name: profile.fullName,
            email: widget.user.email,
            onEdit: _busy ? null : () => _editName(profile.fullName),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (profile.isBlocked)
          Card(
            color: theme.colorScheme.errorContainer,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Text(
                l10n.profileBlockedBody,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
          ),
        if (!profile.isAdultConfirmed)
          Card(
            key: const Key('profile-adult-pending'),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.profileAdultPendingTitle,
                    style: theme.textTheme.titleMedium,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Text(l10n.profileAdultPendingBody),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: _busy ? null : _confirmAdult,
                    child: Text(l10n.profileAdultConfirmAction),
                  ),
                ],
              ),
            ),
          ),
        if (profile.isAdultConfirmed)
          ListTile(
            leading: Icon(
              Icons.verified_outlined,
              color: theme.colorScheme.primary,
            ),
            title: Text(l10n.profileAdultConfirmedLabel),
          ),
        ListTile(
          leading: const Icon(Icons.phone_iphone),
          title: Text(l10n.phoneLabel),
          subtitle: Text(
            profile.isPhoneVerified ? profile.phone! : l10n.phoneNotVerified,
            key: const Key('profile-phone'),
          ),
          trailing: profile.isPhoneVerified
              ? null
              : TextButton(
                  onPressed: () => context.push(AppRoutes.verifyPhone),
                  child: Text(l10n.phoneVerifyShort),
                ),
        ),
        ListTile(
          key: const Key('profile-change-password'),
          leading: const Icon(Icons.lock_outline),
          title: Text(l10n.changePasswordTitle),
          onTap: () => context.push(AppRoutes.changePassword),
        ),
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: Text(l10n.supportTitle),
          onTap: () => context.push(AppRoutes.support),
        ),
        const LegalLinks(),
        const SizedBox(height: AppSpacing.lg),
        const _BusinessModeButton(),
        const SizedBox(height: AppSpacing.sm),
        TextButton(
          onPressed: _busy ? null : _signOut,
          child: Text(l10n.profileSignOutAction),
        ),
        TextButton(
          key: const Key('profile-delete-account'),
          onPressed: _busy ? null : () => context.push(AppRoutes.deleteAccount),
          child: Text(
            l10n.deleteTitle,
            style: TextStyle(color: theme.colorScheme.error),
          ),
        ),
      ],
    );
  }
}

class _EditNameDialog extends StatefulWidget {
  const _EditNameDialog({required this.initial});

  final String initial;

  @override
  State<_EditNameDialog> createState() => _EditNameDialogState();
}

class _EditNameDialogState extends State<_EditNameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    if (_formKey.currentState!.validate()) {
      Navigator.of(context).pop(_controller.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.profileEditNameTitle),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('profile-name-field'),
          controller: _controller,
          autofocus: true,
          maxLength: AuthValidators.maxNameLength,
          textCapitalization: TextCapitalization.words,
          onFieldSubmitted: (_) => _save(),
          validator: (value) => AuthValidators.isValidName(value ?? '')
              ? null
              : l10n.authErrorNameRequired,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.profileCancelAction),
        ),
        FilledButton(onPressed: _save, child: Text(l10n.profileSaveAction)),
      ],
    );
  }
}

/// Arriba del perfil: las iniciales en un círculo dorado, el nombre y el
/// correo.
class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.email,
    required this.onEdit,
  });

  final String name;
  final String email;
  final VoidCallback? onEdit;

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    final letters = parts.take(2).map((p) => p.characters.first.toUpperCase());
    return letters.isEmpty ? '' : letters.join();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(AppTheme.radiusXl),
        border: Border.all(color: AppColors.border),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF241F14), AppColors.charcoalLight],
        ),
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child: Container(
              width: 60,
              height: 60,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: AppColors.goldGradient),
              ),
              child: _initials.isEmpty
                  ? const Icon(Icons.person, color: AppColors.charcoal)
                  : Text(
                      _initials,
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: AppColors.charcoal,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? l10n.profileNameEmpty : name,
                  key: const Key('profile-name'),
                  style: theme.textTheme.headlineSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  email,
                  key: const Key('profile-email'),
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: l10n.profileEditNameAction,
            icon: const Icon(Icons.edit_outlined),
            onPressed: onEdit,
          ),
        ],
      ),
    );
  }
}
