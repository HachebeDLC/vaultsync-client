import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../domain/auth_provider.dart';

/// On a device that has the master key: sends it to a new device that is
/// waiting for it (see key_transfer.dart).
class AddDeviceScreen extends ConsumerStatefulWidget {
  const AddDeviceScreen({super.key});

  @override
  ConsumerState<AddDeviceScreen> createState() => _AddDeviceScreenState();
}

class _AddDeviceScreenState extends ConsumerState<AddDeviceScreen> {
  final _code = TextEditingController();
  Map<String, dynamic>? _pending;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final pending = await ref.read(authRepositoryProvider).pendingKeyTransfer();
      if (mounted) setState(() => _pending = pending);
    } catch (e) {
      if (mounted) setState(() => _error = AppLocalizations.of(context)!.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context)!;
    final pending = _pending;
    if (pending == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).answerKeyTransfer(pending, _code.text);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.keySent)));
      Navigator.of(context).maybePop();
    } on FormatException {
      setState(() => _error = l10n.codeMalformed);
    } catch (e) {
      setState(() => _error = l10n.errorGeneric(e.toString()));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final pending = _pending;
    final deviceName = (pending?['device_name'] as String?)?.trim();

    Widget body;
    if (_loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (pending == null) {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.addDeviceNoRequest),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ],
          const SizedBox(height: 24),
          OutlinedButton(onPressed: _load, child: Text(l10n.checkAgainButton)),
        ],
      );
    } else {
      body = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.addDeviceWaiting(deviceName == null || deviceName.isEmpty ? l10n.aNewDevice : deviceName)),
          const SizedBox(height: 24),
          TextField(
            controller: _code,
            autocorrect: false,
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9\- ]'))],
            decoration: InputDecoration(
              labelText: l10n.transferCodeLabel,
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            onPressed: _busy ? null : _send,
            style: ElevatedButton.styleFrom(minimumSize: const Size(double.infinity, 54)),
            child: Text(l10n.sendKeyButton, style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.addDeviceTitle)),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 400), child: body),
        ),
      ),
    );
  }
}
