import 'package:alpaso/app/router/app_router.dart';
import 'package:alpaso/app/theme/app_spacing.dart';
import 'package:alpaso/features/auth/data/auth_providers.dart';
import 'package:alpaso/features/auth/domain/auth_validators.dart';
import 'package:alpaso/features/auth/presentation/auth_form_widgets.dart';
import 'package:alpaso/features/auth/presentation/auth_messages.dart';
import 'package:alpaso/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// C1. "¿Olvidaste tu contraseña?" (parte 9B).
///
/// Primero el correo; el servidor envía un código de 6 dígitos. Después el
/// código y la contraseña nueva en la misma pantalla. El código se comprueba
/// una sola vez: si la contraseña nueva no sirve, se corrige sin pedir otro.
class PasswordResetScreen extends ConsumerStatefulWidget {
  const PasswordResetScreen({this.initialEmail = '', super.key});

  /// El correo que ya se escribió al intentar entrar.
  final String initialEmail;

  @override
  ConsumerState<PasswordResetScreen> createState() =>
      _PasswordResetScreenState();
}

class _PasswordResetScreenState extends ConsumerState<PasswordResetScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.initialEmail);
  final _code = TextEditingController();
  final _password = TextEditingController();

  /// Ya se envió el código: se pide el código y la contraseña nueva.
  bool _codeSent = false;

  /// El código ya se comprobó y la sesión está abierta.
  bool _verified = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } on Object catch (error) {
      if (!mounted) return;
      setState(
        () => _error = authFailureMessage(AppLocalizations.of(context), error),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendCode() async {
    if (!_formKey.currentState!.validate()) return;
    await _run(() async {
      await ref
          .read(authRepositoryProvider)!
          .sendPasswordResetCode(_email.text);
      if (mounted) setState(() => _codeSent = true);
    });
  }

  Future<void> _resend() => _run(() async {
    await ref.read(authRepositoryProvider)!.sendPasswordResetCode(_email.text);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).resetResent)),
    );
  });

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    await _run(() async {
      final auth = ref.read(authRepositoryProvider)!;
      if (!_verified) {
        await auth.verifyPasswordResetCode(
          email: _email.text,
          code: _code.text,
        );
        if (mounted) setState(() => _verified = true);
      }
      await auth.setNewPassword(_password.text);
      messenger.showSnackBar(SnackBar(content: Text(l10n.resetDone)));
      router.go(AppRoutes.profile);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.resetTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_codeSent) ...[
                    Text(l10n.resetIntro, style: theme.textTheme.bodyLarge),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      key: const Key('reset-email'),
                      controller: _email,
                      keyboardType: TextInputType.emailAddress,
                      autocorrect: false,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) => _sendCode(),
                      decoration: InputDecoration(
                        labelText: l10n.authEmailLabel,
                      ),
                      validator: (value) =>
                          AuthValidators.isValidEmail(value ?? '')
                          ? null
                          : l10n.authErrorEmailInvalid,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_error != null) ...[
                      FormErrorBox(message: _error!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SubmitButton(
                      label: l10n.resetSendCode,
                      busy: _busy,
                      onPressed: _sendCode,
                    ),
                  ] else ...[
                    Text(
                      l10n.resetCodeSent(_email.text.trim()),
                      key: const Key('reset-sent'),
                      style: theme.textTheme.bodyLarge,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      key: const Key('reset-code'),
                      controller: _code,
                      enabled: !_verified,
                      keyboardType: TextInputType.number,
                      autofillHints: const [AutofillHints.oneTimeCode],
                      textInputAction: TextInputAction.next,
                      maxLength: 6,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: l10n.resetCodeLabel,
                        counterText: '',
                      ),
                      validator: (value) =>
                          _verified ||
                              RegExp(r'^\d{6}$').hasMatch(value?.trim() ?? '')
                          ? null
                          : l10n.resetCodeInvalid,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    PasswordField(
                      controller: _password,
                      fieldKey: const Key('reset-new-password'),
                      label: l10n.resetNewPasswordLabel,
                      showHelp: true,
                      isNewPassword: true,
                      onSubmitted: _save,
                      validator: (value) =>
                          AuthValidators.isValidPassword(value ?? '')
                          ? null
                          : l10n.authErrorPasswordShort(
                              AuthValidators.minPasswordLength,
                            ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (_error != null) ...[
                      FormErrorBox(message: _error!),
                      const SizedBox(height: AppSpacing.md),
                    ],
                    SubmitButton(
                      label: l10n.resetSubmit,
                      busy: _busy,
                      onPressed: _save,
                    ),
                    if (!_verified) ...[
                      const SizedBox(height: AppSpacing.sm),
                      TextButton(
                        key: const Key('reset-resend'),
                        onPressed: _busy ? null : _resend,
                        child: Text(l10n.resetResend),
                      ),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                _codeSent = false;
                                _error = null;
                                _code.clear();
                              }),
                        child: Text(l10n.resetOtherEmail),
                      ),
                    ],
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// C7. Cambiar la contraseña desde el perfil (parte 9B). El servidor exige
/// la contraseña actual.
class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final auth = ref.read(authRepositoryProvider);
    if (_busy || auth == null || !_formKey.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await auth.changePassword(
        currentPassword: _current.text,
        newPassword: _password.text,
      );
      messenger.showSnackBar(SnackBar(content: Text(l10n.changePasswordDone)));
      if (mounted) context.pop();
    } on Object catch (error) {
      if (mounted) setState(() => _error = authFailureMessage(l10n, error));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final email = ref.watch(authUserProvider).value?.email ?? '';

    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePasswordTitle)),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: AutofillGroup(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PasswordField(
                    controller: _current,
                    fieldKey: const Key('change-current-password'),
                    label: l10n.changePasswordCurrent,
                    textInputAction: TextInputAction.next,
                    validator: (value) => (value ?? '').isEmpty
                        ? l10n.authErrorPasswordRequired
                        : null,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  PasswordField(
                    controller: _password,
                    fieldKey: const Key('change-new-password'),
                    label: l10n.resetNewPasswordLabel,
                    showHelp: true,
                    isNewPassword: true,
                    onSubmitted: _submit,
                    validator: (value) =>
                        AuthValidators.isValidPassword(value ?? '')
                        ? null
                        : l10n.authErrorPasswordShort(
                            AuthValidators.minPasswordLength,
                          ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_error != null) ...[
                    FormErrorBox(message: _error!),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  SubmitButton(
                    label: l10n.changePasswordSubmit,
                    busy: _busy,
                    onPressed: _submit,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextButton(
                    key: const Key('change-forgot'),
                    onPressed: _busy
                        ? null
                        : () => context.push(
                            AppRoutes.resetPassword,
                            extra: email,
                          ),
                    child: Text(l10n.changePasswordForgot),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
