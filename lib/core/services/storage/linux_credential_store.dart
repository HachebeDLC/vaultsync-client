import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Credential storage for Linux: a JSON file readable only by its owner (0600).
///
/// flutter_secure_storage is stubbed out on Linux (see the
/// `dummy_secure_storage_linux` dependency override): libsecret is often
/// missing or locked there, e.g. in Steam Deck Game Mode. The stub makes every
/// read return null and drops every write. A SharedPreferences mirror used to
/// cover for it, until it was removed on 2026-04-09; from then on Linux kept
/// neither the session nor the master key, so the app asked for a login on
/// every start and refused every upload ("Master key unavailable").
///
/// The file sits next to shared_preferences.json (the application support
/// directory), where the Decky bridge daemon also reads it
/// (linux/vaultsync_bridge.py). It is written to a temporary file that is
/// restricted to 0600 *before* any secret goes into it, then renamed into
/// place, so the secrets are never readable by other users, even for a moment,
/// and a crash never leaves a half-written file.
class LinuxCredentialStore {
  static const fileName = 'credentials.json';

  /// Keys the removed SharedPreferences mirror stored in plain text, in a file
  /// other local users can usually read. Deleted on first use.
  static const legacyPrefKeys = [
    'fallback_auth_token',
    'fallback_refresh_token',
    'fallback_master_key',
    'fallback_user_metadata',
  ];

  final Future<Directory> Function() _directory;
  final Future<void> Function(String path) _restrictToOwner;

  /// Serialises writes so two quick updates (token, then refresh token) can't
  /// interleave their read-modify-write of the file.
  Future<void> _pending = Future.value();
  bool _legacyCleaned = false;

  LinuxCredentialStore({
    Future<Directory> Function()? directory,
    Future<void> Function(String path)? restrictToOwner,
  })  : _directory = directory ?? getApplicationSupportDirectory,
        _restrictToOwner = restrictToOwner ?? _chmod600;

  static Future<void> _chmod600(String path) async {
    final result = await Process.run('chmod', ['600', path]);
    if (result.exitCode != 0) {
      throw FileSystemException('chmod 600 failed: ${result.stderr}', path);
    }
  }

  Future<File> _file() async => File('${(await _directory()).path}/$fileName');

  /// Always read from disk: the bridge daemon rotates the tokens in this file
  /// when it refreshes them, and a cached copy would hand back a revoked one.
  Future<Map<String, String>> _load() async {
    final file = await _file();
    if (!await file.exists()) return {};
    try {
      final decoded = json.decode(await file.readAsString());
      if (decoded is Map) {
        return decoded.map((k, v) => MapEntry(k.toString(), v.toString()));
      }
    } catch (e) {
      developer.log('CREDENTIALS: unreadable $fileName, treating as empty',
          name: 'VaultSync', level: 1000, error: e);
    }
    return {};
  }

  Future<void> _save(Map<String, String> values) async {
    final file = await _file();
    if (values.isEmpty) {
      if (await file.exists()) await file.delete();
      return;
    }
    await file.parent.create(recursive: true);
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString('', flush: true); // create it empty...
    await _restrictToOwner(tmp.path); // ...lock it down...
    await tmp.writeAsString(json.encode(values), flush: true); // ...then fill it
    await tmp.rename(file.path);
  }

  Future<T> _serialised<T>(Future<T> Function() action) {
    final result = _pending.then((_) => action());
    _pending = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<String?> read(String key) async {
    await _cleanLegacy();
    return (await _load())[key];
  }

  Future<void> write(String key, String value) => _serialised(() async {
        await _cleanLegacy();
        final values = await _load();
        values[key] = value;
        await _save(values);
      });

  Future<void> delete(String key) => _serialised(() async {
        final values = await _load();
        if (values.remove(key) != null) await _save(values);
      });

  Future<void> _cleanLegacy() async {
    if (_legacyCleaned) return;
    _legacyCleaned = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final key in legacyPrefKeys) {
        if (prefs.containsKey(key)) await prefs.remove(key);
      }
    } catch (e) {
      developer.log('CREDENTIALS: could not remove legacy plain-text entries',
          name: 'VaultSync', level: 900, error: e);
    }
  }
}
