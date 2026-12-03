import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:developer' as developer;

import 'linux_credential_store.dart';

/// Secure storage for tokens and the master key.
///
/// FlutterSecureStorage everywhere except Linux, where the plugin is a no-op
/// stub and [LinuxCredentialStore] (a 0600 file) is used instead.
class SecureStorageWrapper {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  static LinuxCredentialStore? _linux =
      Platform.isLinux ? LinuxCredentialStore() : null;

  @visibleForTesting
  static set linuxStoreForTesting(LinuxCredentialStore? store) => _linux = store;

  static Future<String?> read(String key) async {
    try {
      final linux = _linux;
      if (linux != null) return await linux.read(key);
      return await _storage.read(key: key);
    } catch (e) {
      developer.log('SECURE STORAGE READ FAILED: $e', name: 'VaultSync', level: 900);
      return null;
    }
  }

  static Future<void> write(String key, String value) async {
    try {
      final linux = _linux;
      if (linux != null) return await linux.write(key, value);
      await _storage.write(key: key, value: value);
    } catch (e) {
      developer.log('SECURE STORAGE WRITE FAILED: $e', name: 'VaultSync', level: 1000);
    }
  }

  static Future<void> delete(String key) async {
    try {
      final linux = _linux;
      if (linux != null) return await linux.delete(key);
      await _storage.delete(key: key);
    } catch (e) {
      developer.log('SECURE STORAGE DELETE FAILED: $e', name: 'VaultSync', level: 900);
    }
  }
}
