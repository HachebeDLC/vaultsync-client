import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/services/api_client.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/auth_provider.dart';

/// Password reset by e-mail: ask for a code, then set a new password with it
/// and sign in. If the account's key can't come with the new password, the
/// router then shows the key recovery screen.
class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final l10n = AppLocalizations.of(context)!;
    if (_email.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(_email.text);
      setState(() => _codeSent = true);
    } on ApiException catch (e) {
      setState(() => _error = e.statusCode == 503 ? l10n.resetEmailNotConfigured : l10n.errorGeneric(e.message));
    } catch (e) {
      setState(() => _error = l10n.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _reset() async {
    final l10n = AppLocalizations.of(context)!;
    if (_password.text.isEmpty || _code.text.trim().isEmpty) return;
    if (_password.text != _confirm.text) {
      setState(() => _error = l10n.passwordsDontMatch);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).resetPassword(_email.text, _code.text, _password.text);
      // Signing in moves on: to the dashboard, or to key recovery.
      await ref.read(authProvider.notifier).login(_email.text.trim(), _password.text);
    } on ApiException catch (e) {
      setState(() => _error = e.statusCode == 400 ? l10n.resetCodeInvalid : l10n.errorGeneric(e.message));
    } catch (e) {
      setState(() => _error = l10n.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final button = ElevatedButton(
      onPressed: _busy ? null : (_codeSent ? _reset : _sendCode),
      style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 54)),
      child: _busy
          ? const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2))
          : Text(_codeSent ? l10n.setNewPasswordButton : l10n.sendCodeButton,
              style: const TextStyle(fontWeight: FontWeight.bold)),
    );

    return Scaffold(
      appBar: AppBar(title: Text(l10n.forgotPasswordTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 400),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(_codeSent ? l10n.resetCodeSentTo(_email.text.trim()) : l10n.forgotPasswordIntro),
                const SizedBox(height: 24),
                TextField(
                  controller: _email,
                  enabled: !_codeSent,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: l10n.emailLabel,
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.email),
                  ),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: _code,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    decoration: InputDecoration(
                      labelText: l10n.resetCodeLabel,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.pin),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.newPasswordLabel,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.password),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _confirm,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: l10n.confirmPasswordLabel,
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.password),
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
                const SizedBox(height: 24),
                button,
                if (_codeSent)
                  TextButton(
                    onPressed: _busy ? null : _sendCode,
                    child: Text(l10n.resendCodeButton),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
