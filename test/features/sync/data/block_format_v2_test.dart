// Block format 2 (NEOSYN2, AES-256-GCM) end to end on the desktop path: the
// upload writes blocks at format-2 offsets, the download splits the stream by
// the format the server reports, and a block that was changed or moved fails.
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vaultsync_client/core/crypto/block_cipher_v2.dart';
import 'package:vaultsync_client/core/services/api_client.dart';
import 'package:vaultsync_client/features/sync/data/dart_native_crypto.dart';
import 'package:vaultsync_client/features/sync/services/sync_network_service.dart';

class MockApiClient extends Mock implements ApiClient {}

/// Stores uploaded fragments at their offsets and serves the blob back, like
/// the server does, reporting the blob's format.
class FakeServer {
  late HttpServer server;
  final blob = BytesBuilder();
  Uint8List stored = Uint8List(0);
  final capabilityHeaders = <String?>[];
  int? finalizedSize;

  String get url => 'http://127.0.0.1:${server.port}';

  Future<void> start() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((req) async {
      capabilityHeaders.add(req.headers.value(cryptoCapabilityHeader));
      final body = await req.fold<BytesBuilder>(BytesBuilder(), (b, c) => b..add(c)).then((b) => b.toBytes());
      if (req.uri.path == '/api/v1/upload') {
        final offset = int.parse(req.headers.value('x-vaultsync-offset')!);
        if (stored.length < offset + body.length) {
          stored = Uint8List(offset + body.length)..setRange(0, stored.length, stored);
        }
        stored.setRange(offset, offset + body.length, body);
      } else if (req.uri.path == '/api/v1/upload/finalize') {
        finalizedSize = json.decode(utf8.decode(body))['size'] as int;
      } else if (req.uri.path == '/api/v1/download') {
        req.response.headers.set('x-vaultsync-encrypted', 'true');
        req.response.headers.set('x-vaultsync-format', utf8.decode(stored.sublist(0, 7)) == 'NEOSYN2' ? '2' : '1');
        req.response.add(stored);
      }
      await req.response.close();
    });
  }
}

void main() {
  final keyBytes = Uint8List.fromList(List.generate(32, (i) => i));
  final masterKey = base64Url.encode(keyBytes);
  late Directory tmp;
  late FakeServer fake;

  setUp(() async {
    tmp = await Directory.systemTemp.createTemp('v2_');
    fake = FakeServer();
    await fake.start();
  });

  tearDown(() async {
    await fake.server.close(force: true);
    await tmp.delete(recursive: true);
  });

  Uint8List randomBytes(int n) {
    final r = Random(n);
    return Uint8List.fromList(List.generate(n, (_) => r.nextInt(256)));
  }

  Future<void> upload(File file, int format) => DartNativeCrypto.uploadFileNative({
        'url': '${fake.url}/api/v1/upload',
        'token': 't',
        'masterKey': masterKey,
        'remotePath': 'gba/game.srm',
        'uri': file.path,
        'hash': 'h',
        'format': format,
      });

  Future<Uint8List> download(int size) async {
    await DartNativeCrypto.downloadFileNative({
      'url': '${fake.url}/api/v1/download',
      'token': 't',
      'masterKey': masterKey,
      'remoteFilename': 'gba/game.srm',
      'uri': tmp.path,
      'localFilename': 'out.srm',
      'fileSize': size,
    });
    return File('${tmp.path}/out.srm').readAsBytes();
  }

  for (final format in [1, 2]) {
    test('format $format: upload then download returns the same bytes', () async {
      final data = randomBytes(600000); // two full 256 KB blocks and a partial one
      final file = File('${tmp.path}/in.srm')..writeAsBytesSync(data);
      await upload(file, format);

      expect(utf8.decode(fake.stored.sublist(0, 7)), format == 2 ? 'NEOSYN2' : 'NEOSYNC');
      if (format == 2) {
        expect(fake.stored.length, 600000 + 3 * BlockCipherV2.overhead);
      }
      expect(fake.finalizedSize, 600000);
      expect(await download(600000), data);
      expect(fake.capabilityHeaders, everyElement(cryptoCapability));
    });
  }

  test('format 2 block hashes are the hashes of the uploaded blocks', () async {
    final data = randomBytes(600000);
    final file = File('${tmp.path}/in.srm')..writeAsBytesSync(data);
    await upload(file, 2);
    final ebs = 262144 + BlockCipherV2.overhead;
    final uploaded = [
      for (var o = 0; o < fake.stored.length; o += ebs)
        sha256.convert(fake.stored.sublist(o, min(o + ebs, fake.stored.length))).toString()
    ];
    expect(await DartNativeCrypto.calculateBlockHashes(file.path, masterKey: masterKey, format: 2), uploaded);
    final combined = await DartNativeCrypto.calculateBlockHashesAndHash(file.path, masterKey: masterKey, format: 2);
    expect(combined['blockHashes'], uploaded);
    expect(combined['fileHash'], await DartNativeCrypto.calculateHash(file.path));
  });

  test('a format 2 download with two blocks swapped fails and leaves no file', () async {
    final data = randomBytes(600000);
    await upload(File('${tmp.path}/in.srm')..writeAsBytesSync(data), 2);
    final ebs = 262144 + BlockCipherV2.overhead;
    final s = fake.stored;
    fake.stored = Uint8List.fromList([...s.sublist(ebs, 2 * ebs), ...s.sublist(0, ebs), ...s.sublist(2 * ebs)]);
    await expectLater(download(600000), throwsA(anything));
    expect(File('${tmp.path}/out.srm').existsSync(), isFalse);
  });

  test('CryptoCapabilityClient adds the header to every request', () async {
    String? seen;
    final client = CryptoCapabilityClient(MockClient((req) async {
      seen = req.headers[cryptoCapabilityHeader];
      return http.Response('{}', 200);
    }));
    await client.get(Uri.parse('http://x/y'));
    expect(seen, '1,2,kw');
  });

  group('SyncNetworkService', () {
    late MockApiClient api;
    late SyncNetworkService service;
    late Map<String, dynamic> uploadArgs;
    Map<String, dynamic>? checkBody;

    setUp(() {
      api = MockApiClient();
      service = SyncNetworkService(api);
      service.debugNativeOverride = (method, args) async => uploadArgs = args;
      checkBody = null;
      when(() => api.getBaseUrl()).thenAnswer((_) async => 'http://server');
      when(() => api.getToken()).thenAnswer((_) async => 't');
      when(() => api.getEncryptionKey()).thenAnswer((_) async => masterKey);
      when(() => api.post('/api/v1/blocks/check', body: any(named: 'body'))).thenAnswer((inv) async {
        checkBody = inv.namedArguments[#body] as Map<String, dynamic>;
        return {'missing': [0]};
      });
    });

    Future<void> uploadBig(List<String>? cachedHashes) async {
      final file = File('${tmp.path}/big.srm')..writeAsBytesSync(randomBytes(1500000));
      await service.uploadFile(file.path, 'gba/big.srm',
          systemId: 'gba', relPath: 'big.srm', deviceName: 'Deck',
          onRecordSuccess: (a, b, c, d) {}, plainHash: 'h', localBlockHashes: cachedHashes);
    }

    test('writes format 2 when the server asks, with freshly computed hashes', () async {
      when(() => api.get('/api/v1/crypto')).thenAnswer((_) async => {'write_format': 2});
      await uploadBig(['cached-format-1-hash']);
      expect(uploadArgs['format'], 2);
      expect(checkBody!['format'], 2);
      expect(checkBody!['blocks'], isNot(contains('cached-format-1-hash')));
      expect(checkBody!['blocks'], hasLength(6));
    });

    test('writes format 1, with the cached hashes, when the server asks for 1', () async {
      when(() => api.get('/api/v1/crypto')).thenAnswer((_) async => {'write_format': 1});
      await uploadBig(['cached']);
      expect(uploadArgs['format'], 1);
      expect(checkBody, {'path': 'gba/big.srm', 'blocks': ['cached'], 'format': 1});
    });

    test('writes format 1 when the server cannot say (older server)', () async {
      when(() => api.get('/api/v1/crypto')).thenThrow(ApiException(404, 'Not Found'));
      await uploadBig(null);
      expect(uploadArgs['format'], 1);
    });
  });
}
