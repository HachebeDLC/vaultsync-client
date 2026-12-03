// The master key across a password reset: login with each key_status, the
// key transfer between two devices, the recovery code, and a vault reset,
// against an in-memory stand-in for the server's account routes.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vaultsync_client/core/crypto/key_wrap.dart';
import 'package:vaultsync_client/core/services/api_client.dart';
import 'package:vaultsync_client/features/auth/data/auth_repository.dart';

/// The server side of /login and /api/v1/auth/*, for one account.
class FakeServer {
  String password = 'old';
  String? wrappedKey;
  String? recoveryWrappedKey;
  bool keyReset = false;
  bool vaultEmptied = false;
  Map<String, dynamic>? transfer;
  int _ids = 0;

  String get status => wrappedKey != null ? 'wrapped' : (keyReset ? 'missing' : 'derived');

  Map<String, dynamic> keyFields() =>
      {'key_status': status, 'wrapped_key': wrappedKey, 'has_recovery_code': recoveryWrappedKey != null};

  void resetPassword(String newPassword) {
    password = newPassword;
    wrappedKey = null;
    keyReset = true;
  }

  Map<String, dynamic> handle(String method, String path, Map<String, dynamic>? body) {
    switch ('$method $path') {
      case 'POST /login':
        if (body!['password'] != password) throw ApiException(401, 'Invalid credentials');
        return {
          'token': 'a',
          'refresh_token': 'r',
          'user': {'id': '1', 'email': 'u@x', 'salt': 'salt', ...keyFields()},
        };
      case 'GET /api/v1/auth/key':
        return {...keyFields(), 'recovery_wrapped_key': recoveryWrappedKey};
      case 'PUT /api/v1/auth/key':
        if (body!['wrapped_key'] != null) wrappedKey = body['wrapped_key'] as String;
        if (body['recovery_wrapped_key'] != null) {
          final v = body['recovery_wrapped_key'] as String;
          recoveryWrappedKey = v.isEmpty ? null : v;
        }
        return keyFields();
      case 'POST /api/v1/auth/key/reset-vault':
        if (status != 'missing') throw ApiException(409, 'not missing');
        vaultEmptied = true;
        keyReset = false;
        recoveryWrappedKey = null;
        return keyFields();
      case 'POST /api/v1/auth/key-transfer':
        transfer = {
          'id': 't${++_ids}',
          'device_name': body!['device_name'],
          'public_key': body['public_key'],
          'answered': false,
        };
        return transfer!;
      case 'GET /api/v1/auth/key-transfer':
        if (transfer == null || transfer!['answered'] == true) throw ApiException(404, 'none');
        return transfer!;
    }
    final t = transfer;
    if (t != null && path == '/api/v1/auth/key-transfer/${t['id']}') {
      if (method == 'GET') return t;
      if (method == 'DELETE') {
        transfer = null;
        return {};
      }
    }
    if (t != null && method == 'POST' && path == '/api/v1/auth/key-transfer/${t['id']}/answer') {
      if (t['answered'] == true) throw ApiException(409, 'answered');
      t
        ..['answered'] = true
        ..['responder_public_key'] = body!['public_key']
        ..['payload'] = body['payload'];
      return {'status': 'ok'};
    }
    throw ApiException(404, '$method $path');
  }
}

/// One device: its secure storage, talking to [server].
class FakeDevice extends Mock implements ApiClient {
  final FakeServer server;
  final storage = <String, String>{};
  FakeDevice(this.server);

  @override
  Future<Map<String, dynamic>> post(String endpoint, {Map<String, dynamic>? body}) async =>
      server.handle('POST', endpoint, body);
  @override
  Future<Map<String, dynamic>> get(String endpoint, {Map<String, String>? queryParams}) async =>
      server.handle('GET', endpoint, null);
  @override
  Future<Map<String, dynamic>> put(String endpoint, {Map<String, dynamic>? body}) async =>
      server.handle('PUT', endpoint, body);
  @override
  Future<Map<String, dynamic>> delete(String endpoint, {Map<String, dynamic>? body}) async =>
      server.handle('DELETE', endpoint, body);

  @override
  Future<void> setToken(String token) async {}
  @override
  Future<void> setRefreshToken(String token) async {}
  @override
  Future<void> setUserMetadata(Map<String, dynamic> metadata) async {}

  /// A fast stand-in for PBKDF2: what matters is that each password gives
  /// its own key.
  @override
  Future<Uint8List> derivePasswordKey(String password, String salt) async =>
      Uint8List.fromList(List.generate(32, (i) => (utf8.encode('$password/$salt').fold<int>(i, (a, b) => a * 31 + b)) & 0xFF));

  @override
  Future<void> saveMasterKey(Uint8List key) async {
    storage['master_key'] = base64Url.encode(key);
    storage.remove('password_key');
  }

  @override
  Future<void> savePendingPasswordKey(Uint8List key) async {
    storage.remove('master_key');
    storage['password_key'] = base64Url.encode(key);
  }

  @override
  Future<Uint8List?> getPendingPasswordKey() async =>
      storage['password_key'] == null ? null : base64Url.decode(storage['password_key']!);

  @override
  Future<String?> getEncryptionKey() async => storage['master_key'];

  @override
  Future<Uint8List?> getMasterKeyBytes() async =>
      storage['master_key'] == null ? null : base64Url.decode(storage['master_key']!);

  Uint8List? get masterKey => storage['master_key'] == null ? null : base64Url.decode(storage['master_key']!);
}

void main() {
  late FakeServer server;
  late FakeDevice deck, phone;
  late AuthRepository onDeck, onPhone;

  setUp(() {
    server = FakeServer();
    deck = FakeDevice(server);
    phone = FakeDevice(server);
    onDeck = AuthRepository(deck);
    onPhone = AuthRepository(phone);
  });

  test('an account from before wrapping keeps its key and gets a wrapped copy', () async {
    final user = await onDeck.login('u@x', 'old');
    expect(user!.keyMissing, isFalse);
    final derived = await deck.derivePasswordKey('old', 'salt');
    expect(deck.masterKey, derived);
    expect(server.status, 'wrapped');
    expect(KeyWrap.unwrap(server.wrappedKey!, KeyWrap.passwordKek(derived), KeyWrap.purposePassword), derived);
  });

  test('a second device unwraps the same key', () async {
    await onDeck.login('u@x', 'old');
    final user = await onPhone.login('u@x', 'old');
    expect(user!.keyMissing, isFalse);
    expect(phone.masterKey, deck.masterKey);
  });

  group('after a password reset', () {
    late Uint8List key;

    setUp(() async {
      await onDeck.login('u@x', 'old');
      key = deck.masterKey!;
      server.resetPassword('new');
    });

    test('login reports the key missing and keeps no master key', () async {
      final user = await onPhone.login('u@x', 'new');
      expect(user!.keyMissing, isTrue);
      expect(phone.masterKey, isNull);
      expect(await onPhone.hasMasterKey(), isFalse);
    });

    test('the key comes over from the signed-in device and is wrapped with the new password', () async {
      await onPhone.login('u@x', 'new');
      final started = await onPhone.startKeyTransfer('Phone');
      expect(await onPhone.pollKeyTransfer(started.request, started.id), isFalse);

      final pending = await onDeck.pendingKeyTransfer();
      expect(pending!['device_name'], 'Phone');
      await onDeck.answerKeyTransfer(pending, started.request.displayCode);

      expect(await onPhone.pollKeyTransfer(started.request, started.id), isTrue);
      expect(phone.masterKey, key);
      expect(server.status, 'wrapped');

      // A third device now just signs in with the new password.
      final tablet = FakeDevice(server);
      final user = await AuthRepository(tablet).login('u@x', 'new');
      expect(user!.keyMissing, isFalse);
      expect(tablet.masterKey, key);
    });

    test('a mistyped code fails on the new device, which can start again', () async {
      await onPhone.login('u@x', 'new');
      final first = await onPhone.startKeyTransfer('Phone');
      final pending = await onDeck.pendingKeyTransfer();
      final wrongCode = (await onPhone.startKeyTransfer('x')).request.displayCode;
      // That started a new request; answer the first one with the wrong code.
      server.transfer = {...pending!, 'answered': false};
      await onDeck.answerKeyTransfer(pending, wrongCode);
      await expectLater(onPhone.pollKeyTransfer(first.request, first.id), throwsFormatException);
      expect(phone.masterKey, isNull);
    });

    test('the recovery code brings the key back', () async {
      // Set up on the deck before the reset is noticed there.
      final code = RecoveryCode.generate();
      await onDeck.setRecoveryCode(code);
      expect((await onDeck.keyInfo())['has_recovery_code'], isTrue);

      await onPhone.login('u@x', 'new');
      await expectLater(onPhone.useRecoveryCode(RecoveryCode.generate().display), throwsFormatException);
      await expectLater(onPhone.useRecoveryCode('ABCD'), throwsFormatException);
      await onPhone.useRecoveryCode(code.display.toLowerCase());
      expect(phone.masterKey, key);
      expect(server.status, 'wrapped');
    });

    test('without a recovery code, using one says so', () async {
      await onPhone.login('u@x', 'new');
      await expectLater(
        onPhone.useRecoveryCode(RecoveryCode.generate().display),
        throwsA(isA<FormatException>().having((e) => e.message, 'message', contains('no recovery code'))),
      );
    });

    test('starting over empties the vault and uses the new password key', () async {
      await onPhone.login('u@x', 'new');
      await onPhone.resetVault();
      expect(server.vaultEmptied, isTrue);
      expect(phone.masterKey, await phone.derivePasswordKey('new', 'salt'));
      expect(phone.masterKey, isNot(key));
      expect(server.status, 'wrapped');
    });
  });

  test('a stored copy that does not open counts as missing, not as a crash', () async {
    await onDeck.login('u@x', 'old');
    server.wrappedKey = KeyWrap.wrap(Uint8List(32), Uint8List(32), KeyWrap.purposePassword);
    final user = await onPhone.login('u@x', 'old');
    expect(user!.keyMissing, isTrue);
  });

  test('an older server without key_status still gets the derived key', () async {
    final legacy = _LegacyDevice(FakeServer());
    final user = await AuthRepository(legacy).login('u@x', 'old');
    expect(user!.keyMissing, isFalse);
    expect(legacy.masterKey, await legacy.derivePasswordKey('old', 'salt'));
  });

  test('removing the recovery code', () async {
    await onDeck.login('u@x', 'old');
    await onDeck.setRecoveryCode(RecoveryCode.generate());
    await onDeck.removeRecoveryCode();
    expect(server.recoveryWrappedKey, isNull);
  });
}

/// A server from before key wrapping: no key fields, no /api/v1/auth/key.
class _LegacyDevice extends FakeDevice {
  _LegacyDevice(super.server);

  @override
  Future<Map<String, dynamic>> post(String endpoint, {Map<String, dynamic>? body}) async =>
      {'token': 'a', 'refresh_token': 'r', 'user': {'id': '1', 'email': 'u@x', 'salt': 'salt'}};

  @override
  Future<Map<String, dynamic>> put(String endpoint, {Map<String, dynamic>? body}) async =>
      throw ApiException(404, 'Not Found');
}
