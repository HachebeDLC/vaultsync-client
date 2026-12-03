import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/crypto/key_transfer.dart';
import '../../../core/services/api_client.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../sync/data/sync_repository.dart';
import '../domain/auth_provider.dart';

/// Shown when signed in without the master key (after a password reset).
/// Gets it from another signed-in device, from the recovery code, or, as a
/// last resort, empties the account.
class KeyRecoveryScreen extends ConsumerStatefulWidget {
  const KeyRecoveryScreen({super.key});

  @override
  ConsumerState<KeyRecoveryScreen> createState() => _KeyRecoveryScreenState();
}

class _KeyRecoveryScreenState extends ConsumerState<KeyRecoveryScreen> {
  static const _pollEvery = Duration(seconds: 3);

  KeyTransferRequest? _request;
  String? _transferId;
  Timer? _poll;
  bool _polling = false;
  String? _transferNote;

  final _recoveryCode = TextEditingController();
  bool _busy = false;
  String? _recoveryError;

  @override
  void initState() {
    super.initState();
    _startTransfer();
  }

  @override
  void dispose() {
    _poll?.cancel();
    final id = _transferId;
    if (id != null) unawaited(ref.read(authRepositoryProvider).cancelKeyTransfer(id));
    _recoveryCode.dispose();
    super.dispose();
  }

  Future<void> _startTransfer({String? note}) async {
    _poll?.cancel();
    final repo = ref.read(authRepositoryProvider);
    try {
      // ignore: invalid_use_of_visible_for_testing_member
      final deviceName = await ref.read(syncRepositoryProvider).getDeviceNameInternal();
      final started = await repo.startKeyTransfer(deviceName);
      if (!mounted) {
        unawaited(repo.cancelKeyTransfer(started.id));
        return;
      }
      setState(() {
        _request = started.request;
        _transferId = started.id;
        _transferNote = note;
      });
      _poll = Timer.periodic(_pollEvery, (_) => _checkTransfer());
    } catch (e) {
      if (mounted) setState(() => _transferNote = AppLocalizations.of(context)!.errorGeneric(e.toString()));
    }
  }

  Future<void> _checkTransfer() async {
    final request = _request, id = _transferId;
    if (request == null || id == null || _polling) return;
    _polling = true;
    final l10n = AppLocalizations.of(context)!;
    try {
      if (await ref.read(authRepositoryProvider).pollKeyTransfer(request, id)) {
        _transferId = null;
        _done();
      }
    } on FormatException {
      _transferId = null;
      await _startTransfer(note: l10n.transferCodeMismatch);
    } on ApiException catch (e) {
      if (e.statusCode == 404) {
        _transferId = null;
        await _startTransfer();
      }
    } catch (_) {
      // Offline for a moment: try again on the next tick.
    } finally {
      _polling = false;
    }
  }

  void _done() {
    _poll?.cancel();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.keyRestored)));
    // The router leaves this screen once the key is there.
    ref.read(authProvider.notifier).keyArrived();
  }

  Future<void> _useRecoveryCode() async {
    final l10n = AppLocalizations.of(context)!;
    if (_recoveryCode.text.trim().isEmpty) return;
    setState(() {
      _busy = true;
      _recoveryError = null;
    });
    try {
      await ref.read(authRepositoryProvider).useRecoveryCode(_recoveryCode.text);
      _done();
    } on FormatException catch (e) {
      setState(() => _recoveryError = e.message.contains('no recovery code')
          ? l10n.noRecoveryCodeSet
          : e.message.startsWith('Malformed')
              ? l10n.codeMalformed
              : l10n.recoveryCodeWrong);
    } catch (e) {
      setState(() => _recoveryError = l10n.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startOver() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.startOverConfirmTitle),
        content: Text(l10n.startOverConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancelButton)),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.startOverButton, style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await ref.read(authRepositoryProvider).resetVault();
      _done();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.errorGeneric(e.toString()))));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final code = _request?.displayCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.keyRecoveryTitle),
        automaticallyImplyLeading: false,
        actions: [
          TextButton(
            onPressed: () => ref.read(authProvider.notifier).logout(),
            child: Text(l10n.logoutButton),
          ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.keyRecoveryIntro),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.fromOtherDeviceTitle, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 8),
                        Text(l10n.fromOtherDeviceSteps),
                        const SizedBox(height: 16),
                        if (code == null)
                          const Center(child: CircularProgressIndicator())
                        else
                          SelectableText(
                            code,
                            key: const Key('transferCode'),
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall?.copyWith(
                              fontFamily: 'monospace',
                              letterSpacing: 2,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        const SizedBox(height: 12),
                        if (_transferNote != null)
                          Text(_transferNote!, style: TextStyle(color: theme.colorScheme.error)),
                        Row(
                          children: [
                            const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                            const SizedBox(width: 12),
                            Expanded(child: Text(l10n.waitingForOtherDevice)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(l10n.useRecoveryCodeTitle, style: theme.textTheme.titleMedium),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _recoveryCode,
                          autocorrect: false,
                          textCapitalization: TextCapitalization.characters,
                          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\- ]'))],
                          decoration: InputDecoration(
                            labelText: l10n.recoveryCodeLabel,
                            border: const OutlineInputBorder(),
                            errorText: _recoveryError,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: _busy ? null : _useRecoveryCode,
                          child: Text(l10n.restoreKeyButton),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ExpansionTile(
                  title: Text(l10n.startOverTitle),
                  childrenPadding: const EdgeInsets.all(16),
                  children: [
                    Text(l10n.startOverBody),
                    const SizedBox(height: 12),
                    OutlinedButton(
                      onPressed: _busy ? null : _startOver,
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                      child: Text(l10n.startOverButton),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
