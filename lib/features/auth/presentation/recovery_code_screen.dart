import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/crypto/key_wrap.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../domain/auth_provider.dart';

/// The optional recovery code: create (or replace) it and show it once, or
/// remove it. Opened from Settings, and once right after sign-up
/// ([afterSignUp]), where it can be skipped.
class RecoveryCodeScreen extends ConsumerStatefulWidget {
  final bool afterSignUp;
  const RecoveryCodeScreen({super.key, this.afterSignUp = false});

  @override
  ConsumerState<RecoveryCodeScreen> createState() => _RecoveryCodeScreenState();
}

class _RecoveryCodeScreenState extends ConsumerState<RecoveryCodeScreen> {
  bool? _hasCode;
  RecoveryCode? _newCode;
  bool _saved = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.afterSignUp) {
      _hasCode = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final info = await ref.read(authRepositoryProvider).keyInfo();
      if (mounted) setState(() => _hasCode = info['has_recovery_code'] == true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasCode = false;
          _error = AppLocalizations.of(context)!.errorGeneric(e.toString());
        });
      }
    }
  }

  void _leave() {
    if (widget.afterSignUp) {
      context.go('/');
    } else {
      Navigator.of(context).maybePop();
    }
  }

  Future<void> _create() async {
    final code = RecoveryCode.generate();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      // Stored before it is shown, so what the user writes down always works.
      await ref.read(authRepositoryProvider).setRecoveryCode(code);
      setState(() {
        _newCode = code;
        _hasCode = true;
        _saved = false;
      });
    } catch (e) {
      setState(() => _error = AppLocalizations.of(context)!.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _remove() async {
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).removeRecoveryCode();
      setState(() => _hasCode = false);
    } catch (e) {
      setState(() => _error = AppLocalizations.of(context)!.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final newCode = _newCode;

    final children = <Widget>[Text(l10n.recoveryCodeIntro), const SizedBox(height: 24)];

    if (newCode != null) {
      children.addAll([
        SelectableText(
          newCode.display,
          key: const Key('recoveryCode'),
          textAlign: TextAlign.center,
          style: theme.textTheme.titleLarge?.copyWith(fontFamily: 'monospace', letterSpacing: 1.5),
        ),
        TextButton.icon(
          icon: const Icon(Icons.copy),
          label: Text(l10n.copyButton),
          onPressed: () {
            Clipboard.setData(ClipboardData(text: newCode.display));
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.codeCopied)));
          },
        ),
        const SizedBox(height: 8),
        Text(l10n.recoveryCodeShowOnce),
        CheckboxListTile(
          value: _saved,
          onChanged: (v) => setState(() => _saved = v ?? false),
          title: Text(l10n.recoveryCodeSavedCheckbox),
          controlAffinity: ListTileControlAffinity.leading,
          contentPadding: EdgeInsets.zero,
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          onPressed: _saved
              ? () {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.recoveryCodeDone)));
                  _leave();
                }
              : null,
          child: Text(l10n.doneButton),
        ),
      ]);
    } else if (_hasCode == null) {
      children.add(const Center(child: CircularProgressIndicator()));
    } else {
      children.addAll([
        Text(_hasCode! ? l10n.recoveryCodeIsSet : l10n.recoveryCodeNotSet, style: theme.textTheme.titleMedium),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: _busy ? null : _create,
          style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 54)),
          child: Text(_hasCode! ? l10n.replaceRecoveryCodeButton : l10n.createRecoveryCodeButton),
        ),
        if (_hasCode!)
          TextButton(onPressed: _busy ? null : _remove, child: Text(l10n.removeRecoveryCodeButton)),
        if (widget.afterSignUp) TextButton(onPressed: _leave, child: Text(l10n.skipButton)),
      ]);
    }
    if (_error != null) {
      children.addAll([
        const SizedBox(height: 12),
        Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
      ]);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.recoveryCodeTitle),
        automaticallyImplyLeading: !widget.afterSignUp,
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    );
  }
}
