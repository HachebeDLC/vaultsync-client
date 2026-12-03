import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaultsync_client/core/services/storage/linux_credential_store.dart';

/// The Linux replacement for flutter_secure_storage, which is a no-op stub on
/// Linux: without it the session and the master key were never kept.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory dir;
  late LinuxCredentialStore store;
  late File file;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('vaultsync_creds_');
    store = LinuxCredentialStore(directory: () async => dir);
    file = File('${dir.path}/${LinuxCredentialStore.fileName}');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  int mode(File f) => f.statSync().mode & 0x1FF;

  test('keeps what it is given, across instances (i.e. app restarts)', () async {
    await store.write('master_key', 'mk');
    await store.write('auth_token', 'tok');

    final restarted = LinuxCredentialStore(directory: () async => dir);
    expect(await restarted.read('master_key'), 'mk');
    expect(await restarted.read('auth_token'), 'tok');
    expect(await restarted.read('missing'), isNull);
  }, testOn: 'linux || mac-os');

  test('the file is only readable by its owner, and no temp file is left', () async {
    await store.write('master_key', 'mk');

    expect(mode(file), 0x180, reason: 'expected 0600, got ${mode(file).toRadixString(8)}');
    expect(dir.listSync().map((e) => e.uri.pathSegments.last), [LinuxCredentialStore.fileName]);
  }, testOn: 'linux || mac-os');

  test('permissions are restricted before any secret is written', () async {
    final sizesWhenRestricted = <int>[];
    store = LinuxCredentialStore(
      directory: () async => dir,
      restrictToOwner: (path) async {
        sizesWhenRestricted.add(File(path).lengthSync());
        await Process.run('chmod', ['600', path]);
      },
    );

    await store.write('master_key', 'secret');

    expect(sizesWhenRestricted, [0]);
  }, testOn: 'linux || mac-os');

  test('if permissions cannot be restricted, no secret is stored', () async {
    store = LinuxCredentialStore(
      directory: () async => dir,
      restrictToOwner: (_) async => throw const FileSystemException('chmod failed'),
    );

    await expectLater(store.write('master_key', 'secret'), throwsA(isA<FileSystemException>()));

    expect(file.existsSync(), isFalse);
    for (final f in dir.listSync().whereType<File>()) {
      expect(f.readAsStringSync(), isNot(contains('secret')));
    }
  });

  test('delete removes one key, and the file once it is empty', () async {
    await store.write('auth_token', 'tok');
    await store.write('master_key', 'mk');

    await store.delete('auth_token');
    expect(await store.read('auth_token'), isNull);
    expect(await store.read('master_key'), 'mk');

    await store.delete('master_key');
    expect(file.existsSync(), isFalse);
  }, testOn: 'linux || mac-os');

  test('reads what another process wrote (the Decky bridge rotates tokens)', () async {
    await store.write('refresh_token', 'old');

    // The bridge daemon rewrites the file after refreshing.
    file.writeAsStringSync(json.encode({'refresh_token': 'new'}));

    expect(await store.read('refresh_token'), 'new');
  }, testOn: 'linux || mac-os');

  test('concurrent writes all land', () async {
    await Future.wait([
      store.write('auth_token', 'tok'),
      store.write('refresh_token', 'ref'),
      store.write('master_key', 'mk'),
      store.write('user_metadata', '{}'),
    ]);

    expect(json.decode(file.readAsStringSync()), {
      'auth_token': 'tok',
      'refresh_token': 'ref',
      'master_key': 'mk',
      'user_metadata': '{}',
    });
  }, testOn: 'linux || mac-os');

  test('an unreadable file reads as empty and is replaced on the next write', () async {
    file.writeAsStringSync('{not json');

    expect(await store.read('master_key'), isNull);
    await store.write('master_key', 'mk');
    expect(await store.read('master_key'), 'mk');
  }, testOn: 'linux || mac-os');

  test('removes the plain-text copies the old SharedPreferences mirror left', () async {
    SharedPreferences.setMockInitialValues({
      'fallback_master_key': 'plain-text key',
      'fallback_auth_token': 'tok',
      'fallback_refresh_token': 'ref',
      'fallback_user_metadata': '{}',
      'api_base_url': 'https://vault.example',
    });

    await store.read('master_key');

    final prefs = await SharedPreferences.getInstance();
    for (final key in LinuxCredentialStore.legacyPrefKeys) {
      expect(prefs.containsKey(key), isFalse, reason: key);
    }
    expect(prefs.getString('api_base_url'), 'https://vault.example');
  });
}
