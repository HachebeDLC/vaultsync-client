import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:vaultsync_client/core/services/api_client.dart';

/// A server that accepts the request and never answers — what a stalled
/// connection looked like on the AYN Thor.
class _NeverRespondingClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) =>
      Completer<http.StreamedResponse>().future;
}

void main() {
  test('a request whose response never arrives fails with a TimeoutException', () async {
    final client = TimeoutClient(_NeverRespondingClient(), timeout: const Duration(milliseconds: 50));
    await expectLater(
      client.post(Uri.parse('https://example.invalid/refresh'), body: '{}'),
      throwsA(isA<TimeoutException>()),
    );
  });

  test('a prompt response passes through unchanged', () async {
    final client = TimeoutClient(
      _EchoClient(),
      timeout: const Duration(seconds: 5),
    );
    final response = await client.get(Uri.parse('https://example.invalid/ok'));
    expect(response.statusCode, 200);
    expect(response.body, 'ok');
  });
}

class _EchoClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async =>
      http.StreamedResponse(Stream.value('ok'.codeUnits), 200);
}
