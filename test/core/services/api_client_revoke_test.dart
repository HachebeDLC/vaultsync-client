import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vaultsync_client/core/services/api_client.dart';
import 'package:vaultsync_client/core/services/storage/linux_credential_store.dart';
import 'package:vaultsync_client/core/services/storage/secure_storage_wrapper.dart';
import 'package:vaultsync_client/features/auth/data/auth_repository.dart';

/// Signing out used to only delete the tokens on the device; the refresh
/// token stayed valid on the server for 30 days.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late List<String> calls;

  setUp(() {
    calls = [];
    SharedPreferences.setMockInitialValues({'api_base_url': 'https://vault.example'});
  });

  String describe(http.Request r) {
    final body = r.body.isEmpty ? {} : json.decode(r.body) as Map;
    return '${r.url.path} auth=${r.headers['Authorization'] ?? '-'} refresh=${body['refresh_token'] ?? '-'}';
  }

  ApiClient clientAnswering(http.Response Function(http.Request) answer) =>
      ApiClient(client: MockClient((r) async {
        calls.add(describe(r));
        return answer(r);
      }));

  test('revokes the refresh token with the current access token', () async {
    final api = clientAnswering((_) => http.Response('{"status":"ok"}', 200));

    await api.revokeSession('access', 'refresh');

    expect(calls, ['/logout auth=Bearer access refresh=refresh']);
  });

  test('with an expired access token, exchanges the refresh token and revokes the new one', () async {
    final api = clientAnswering((r) {
      if (r.url.path == '/refresh') {
        return http.Response(json.encode({'token': 'access2', 'refresh_token': 'refresh2'}), 200);
      }
      return r.headers['Authorization'] == 'Bearer access2'
          ? http.Response('{"status":"ok"}', 200)
          : http.Response('expired', 401);
    });

    await api.revokeSession('expired', 'refresh');

    expect(calls, [
      '/logout auth=Bearer expired refresh=refresh',
      '/refresh auth=- refresh=refresh',
      '/logout auth=Bearer access2 refresh=refresh2',
    ]);
  });

  test('stops when the refresh token is already revoked', () async {
    final api = clientAnswering((_) => http.Response('nope', 401));

    await api.revokeSession('expired', 'refresh');

    expect(calls, ['/logout auth=Bearer expired refresh=refresh', '/refresh auth=- refresh=refresh']);
  });

  test('never throws when the server is unreachable', () async {
    final api = ApiClient(client: MockClient((_) async => throw http.ClientException('offline')));

    await api.revokeSession('access', 'refresh');
  });

  test('does nothing without a refresh token', () async {
    final api = clientAnswering((_) => http.Response('', 200));

    await api.revokeSession('access', null);

    expect(calls, isEmpty);
  });

  test('AuthRepository.logout clears the device at once and revokes on the server', () async {
    final dir = Directory.systemTemp.createTempSync('vaultsync_logout_');
    final store = LinuxCredentialStore(directory: () async => dir);
    SecureStorageWrapper.linuxStoreForTesting = store;
    addTearDown(() {
      SecureStorageWrapper.linuxStoreForTesting = null;
      dir.deleteSync(recursive: true);
    });
    final api = clientAnswering((_) => http.Response('{"status":"ok"}', 200));
    await api.setToken('access');
    await api.setRefreshToken('refresh');

    await AuthRepository(api).logout();

    expect(await api.getToken(), isNull);
    expect(await api.getRefreshToken(), isNull);
    expect(await store.read('refresh_token'), isNull, reason: 'gone from storage too');
    await pumpEventQueue();
    expect(calls, ['/logout auth=Bearer access refresh=refresh']);
  }, testOn: 'linux || mac-os');
}
