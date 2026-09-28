import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:vaultsync_client/features/sync/services/sse_connection.dart';

void main() {
  group('SseEventParser', () {
    late SseEventParser parser;

    setUp(() {
      parser = SseEventParser();
    });

    test('dispatches a simple single-line data event on blank line', () {
      expect(parser.feed('data: hello'), isNull);
      final event = parser.feed('');
      expect(event, isNotNull);
      expect(event!.data, 'hello');
      expect(event.event, isNull);
      expect(event.id, isNull);
    });

    test('joins multi-line data fields with \\n', () {
      parser.feed('data: line one');
      parser.feed('data: line two');
      parser.feed('data: line three');
      final event = parser.feed('');
      expect(event!.data, 'line one\nline two\nline three');
    });

    test('ignores comment lines starting with a colon', () {
      parser.feed(': this is a keep-alive comment');
      parser.feed('data: real data');
      final event = parser.feed('');
      expect(event!.data, 'real data');
    });

    test('a comment-only block dispatches nothing', () {
      expect(parser.feed(': just a comment'), isNull);
      expect(parser.feed(''), isNull);
    });

    test('captures event and id fields alongside data', () {
      parser.feed('event: romm_save_newer');
      parser.feed('id: 42');
      parser.feed('data: {"path":"a.sav"}');
      final event = parser.feed('');
      expect(event!.event, 'romm_save_newer');
      expect(event.id, '42');
      expect(event.data, '{"path":"a.sav"}');
    });

    test('fields reset after each dispatch', () {
      parser.feed('event: first');
      parser.feed('id: 1');
      parser.feed('data: a');
      parser.feed('');

      parser.feed('data: b');
      final second = parser.feed('');
      expect(second!.data, 'b');
      expect(second.event, isNull);
      expect(second.id, isNull);
    });

    test('a leading space after the colon is stripped, but no more than one', () {
      parser.feed('data:  two leading spaces');
      final event = parser.feed('');
      expect(event!.data, ' two leading spaces');
    });

    test('a field with no colon is treated as a field name with an empty value', () {
      // "data" alone (no colon) should still count as an empty data line.
      parser.feed('data');
      parser.feed('data:second');
      final event = parser.feed('');
      expect(event!.data, '\nsecond');
    });

    test('retry field is parsed without becoming data', () {
      parser.feed('retry: 10000');
      parser.feed('data: payload');
      final event = parser.feed('');
      expect(event!.data, 'payload');
    });

    test('unknown fields are ignored', () {
      parser.feed('bogus: whatever');
      parser.feed('data: payload');
      final event = parser.feed('');
      expect(event!.data, 'payload');
    });
  });

  group('HttpSseConnection status handling', () {
    test('200 streams parsed events to onEvent', () async {
      final body = 'event: test\ndata: hello\n\ndata: world\n\n';
      final client = MockClient((request) async {
        expect(request.url.toString(), 'https://example.com/events');
        expect(request.headers['Authorization'], 'Bearer tok');
        return http.Response(body, 200);
      });

      final connection = SseConnection(client: client);
      final events = <SseEvent>[];
      final errors = <SseFailure>[];
      var done = false;
      final doneCompleter = Completer<void>();

      await connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {'Authorization': 'Bearer tok'},
        onEvent: events.add,
        onError: errors.add,
        onDone: () {
          done = true;
          doneCompleter.complete();
        },
      );

      await doneCompleter.future.timeout(const Duration(seconds: 5));

      expect(errors, isEmpty);
      expect(done, isTrue);
      expect(events, hasLength(2));
      expect(events[0].event, 'test');
      expect(events[0].data, 'hello');
      expect(events[1].data, 'world');

      connection.close();
    });

    test('401 reports an auth failure and never streams', () async {
      final client = MockClient((request) async {
        return http.Response(jsonEncode({'detail': 'Invalid or expired token'}), 401);
      });

      final connection = SseConnection(client: client);
      final events = <SseEvent>[];
      SseFailure? failure;

      await connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {},
        onEvent: events.add,
        onError: (f) => failure = f,
        onDone: () => fail('onDone should not fire on a 401'),
      );

      expect(events, isEmpty);
      expect(failure, isNotNull);
      expect(failure!.type, SseFailureType.auth);
      expect(failure!.statusCode, 401);

      connection.close();
    });

    test('403 also reports an auth failure', () async {
      final client = MockClient((request) async => http.Response('forbidden', 403));
      final connection = SseConnection(client: client);
      SseFailure? failure;

      await connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {},
        onEvent: (_) {},
        onError: (f) => failure = f,
        onDone: () {},
      );

      expect(failure!.type, SseFailureType.auth);
      expect(failure!.statusCode, 403);
      connection.close();
    });

    test('500 reports a generic failure carrying the status code', () async {
      final client = MockClient((request) async => http.Response('boom', 500));
      final connection = SseConnection(client: client);
      SseFailure? failure;

      await connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {},
        onEvent: (_) {},
        onError: (f) => failure = f,
        onDone: () {},
      );

      expect(failure!.type, SseFailureType.other);
      expect(failure!.statusCode, 500);
      connection.close();
    });

    test('CRLF-terminated lines parse the same as LF', () async {
      final body = 'event: test\r\ndata: line one\r\ndata: line two\r\n\r\n';
      final client = MockClient((request) async => http.Response(body, 200));
      final connection = SseConnection(client: client);
      final events = <SseEvent>[];
      final doneCompleter = Completer<void>();

      await connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {},
        onEvent: events.add,
        onError: (f) => fail('unexpected failure: $f'),
        onDone: doneCompleter.complete,
      );

      await doneCompleter.future.timeout(const Duration(seconds: 5));
      expect(events, hasLength(1));
      expect(events[0].event, 'test');
      expect(events[0].data, 'line one\nline two');
      connection.close();
    });

    test('nothing fires after close', () async {
      final controller = StreamController<List<int>>();
      final client = MockClient.streaming((request, bodyStream) async {
        return http.StreamedResponse(controller.stream, 200);
      });

      final connection = SseConnection(client: client);
      var eventCount = 0;
      var errorCount = 0;
      var doneCount = 0;

      // Don't await connect() to completion before closing — exercise the
      // "close cancels the in-flight subscription" path too.
      unawaited(connection.connect(
        url: Uri.parse('https://example.com/events'),
        headers: {},
        onEvent: (_) => eventCount++,
        onError: (_) => errorCount++,
        onDone: () => doneCount++,
      ));

      // Give the mock request a moment to resolve and subscribe.
      await Future<void>.delayed(const Duration(milliseconds: 20));
      controller.add(utf8.encode('data: before close\n\n'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(eventCount, 1);

      connection.close();

      // Anything pushed or closed after close() must be silently dropped.
      controller.add(utf8.encode('data: after close\n\n'));
      await controller.close();
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(eventCount, 1);
      expect(errorCount, 0);
      expect(doneCount, 0);
    });
  });
}
