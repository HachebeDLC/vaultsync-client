import 'package:flutter_test/flutter_test.dart';
import 'package:vaultsync_client/core/utils/server_url_policy.dart';
import 'package:vaultsync_client/features/startup/presentation/setup_screen.dart';

void main() {
  group('ServerUrlPolicy.isLocalHost', () {
    for (final host in [
      '127.0.0.1', 'localhost', '10.0.0.5', '172.16.0.1', '172.31.255.254',
      '192.168.1.50', '169.254.10.10', '100.64.0.1', '100.101.102.103',
      '::1', '[::1]', 'fd12:3456::1', 'fe80::1', '::ffff:192.168.1.2',
      'apollo', 'nas.local', 'server.lan', 'box.home', 'vault.home.arpa',
      'sync.internal', 'APOLLO.LOCAL',
    ]) {
      test('$host is local', () => expect(ServerUrlPolicy.isLocalHost(host), isTrue));
    }
    for (final host in [
      '8.8.8.8', '172.32.0.1', '172.15.255.255', '100.128.0.1', '192.169.1.1',
      '2001:4860:4860::8888', '::ffff:8.8.8.8', 'vaultsync.example.com',
      'my.duckdns.org', 'local.example.com', '',
    ]) {
      test('"$host" is not local', () => expect(ServerUrlPolicy.isLocalHost(host), isFalse));
    }
  });

  group('ServerUrlPolicy.rejection', () {
    test('allows http on the LAN and https anywhere', () {
      expect(ServerUrlPolicy.rejection(Uri.parse('http://192.168.1.50:5436')), isNull);
      expect(ServerUrlPolicy.rejection(Uri.parse('http://apollo:5436')), isNull);
      expect(ServerUrlPolicy.rejection(Uri.parse('https://vaultsync.example.com')), isNull);
      expect(ServerUrlPolicy.rejection(Uri.parse('https://8.8.8.8')), isNull);
    });

    test('refuses http to a public host', () {
      expect(ServerUrlPolicy.rejection(Uri.parse('http://vaultsync.example.com')), contains('https://'));
      expect(ServerUrlPolicy.rejection(Uri.parse('http://8.8.8.8:5436')), isNotNull);
    });
  });

  group('SetupScreen.normalizeUrl', () {
    test('assumes http for a local address and https otherwise', () {
      expect(SetupScreen.normalizeUrl('192.168.1.50:5436'), 'http://192.168.1.50:5436');
      expect(SetupScreen.normalizeUrl('apollo:5436/'), 'http://apollo:5436');
      expect(SetupScreen.normalizeUrl('vaultsync.example.com'), 'https://vaultsync.example.com');
    });

    test('keeps an explicit scheme', () {
      expect(SetupScreen.normalizeUrl('https://192.168.1.50'), 'https://192.168.1.50');
      expect(SetupScreen.normalizeUrl('http://vaultsync.example.com'), 'http://vaultsync.example.com');
    });
  });
}
