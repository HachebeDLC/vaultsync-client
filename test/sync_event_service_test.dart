import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vaultsync_client/features/sync/services/sync_event_service.dart';
import 'package:vaultsync_client/features/sync/services/sse_connection.dart';
import 'package:vaultsync_client/features/sync/data/sync_repository.dart';
import 'package:vaultsync_client/core/services/api_client.dart';

class MockApiClient extends Mock implements ApiClient {}

class MockSyncRepository extends Mock implements SyncRepository {}

/// A connection double that hands its callbacks to the test instead of
/// making any real network call, so a whole start/401/backoff/restart cycle
/// can be driven by hand under [fakeAsync].
class FakeSseConnection implements SseConnection {
  Uri? url;
  Map<String, String>? headers;
  void Function(SseEvent event)? onEvent;
  void Function(SseFailure failure)? onError;
  void Function()? onDone;
  bool closed = false;

  @override
  Future<void> connect({
    required Uri url,
    required Map<String, String> headers,
    required void Function(SseEvent event) onEvent,
    required void Function(SseFailure failure) onError,
    required void Function() onDone,
  }) async {
    this.url = url;
    this.headers = headers;
    this.onEvent = onEvent;
    this.onError = onError;
    this.onDone = onDone;
  }

  @override
  void close() {
    closed = true;
  }
}

void main() {
  late SyncEventService service;
  late MockApiClient mockApiClient;
  late MockSyncRepository mockRepository;
  late List<FakeSseConnection> connections;
  late String currentToken;

  SseConnectionFactory makeFactory() {
    return () {
      final connection = FakeSseConnection();
      connections.add(connection);
      return connection;
    };
  }

  setUp(() {
    mockApiClient = MockApiClient();
    mockRepository = MockSyncRepository();
    connections = [];
    currentToken = 'initial-token';

    when(() => mockApiClient.getBaseUrl()).thenAnswer((_) async => 'https://vault.example.com');
    when(() => mockApiClient.getToken()).thenAnswer((_) async => currentToken);
    when(() => mockRepository.getDeviceNameInternal()).thenAnswer((_) async => 'TestDevice');
    when(() => mockRepository.handleRemoteEvent(any())).thenAnswer((_) async => null);

    service = SyncEventService(mockApiClient, mockRepository, null, makeFactory());

    registerFallbackValue(<String, dynamic>{});
  });

  group('startListening', () {
    test('connects with the current token, device_name query param and SSE headers', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        expect(connections, hasLength(1));
        final connection = connections.single;
        expect(connection.url!.queryParameters['device_name'], 'TestDevice');
        expect(connection.headers!['Authorization'], 'Bearer initial-token');
        expect(connection.headers!['Accept'], 'text/event-stream');
        verifyNever(() => mockApiClient.refreshAccessToken());
      });
    });

    test('does nothing if there is no token', () {
      currentToken = '';
      when(() => mockApiClient.getToken()).thenAnswer((_) async => null);
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        expect(connections, isEmpty);
      });
    });

    test('marks the service connected once the first event arrives', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        expect(service.isConnected, isFalse);

        connections.single.onEvent!(const SseEvent(data: '{"type":"test_notification","message":"hi"}'));
        expect(service.isConnected, isTrue);
      });
    });

    test('starting again closes the previous connection and cancels any pending reconnect timer', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        final first = connections.single;

        // Server drops the stream -> a backoff timer gets scheduled.
        first.onDone!();
        expect(async.pendingTimers, hasLength(1));
        expect(first.closed, isTrue);

        // Caller restarts before the backoff timer fires.
        service.startListening();
        async.flushMicrotasks();

        expect(async.pendingTimers, isEmpty, reason: 'the stale backoff timer must be cancelled');
        expect(connections, hasLength(2));
        expect(connections[1].closed, isFalse);
      });
    });
  });

  group('401 handling', () {
    test('triggers exactly one refresh, then reconnects with the new token', () {
      when(() => mockApiClient.refreshAccessToken()).thenAnswer((_) async {
        currentToken = 'refreshed-token';
        return true;
      });

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        expect(connections, hasLength(1));
        expect(connections[0].headers!['Authorization'], 'Bearer initial-token');

        connections[0].onError!(const SseFailure(type: SseFailureType.auth, statusCode: 401, message: 'nope'));
        async.flushMicrotasks();

        verify(() => mockApiClient.refreshAccessToken()).called(1);
        expect(connections, hasLength(1), reason: 'reconnect is delayed, not immediate');

        async.elapse(const Duration(seconds: 1));

        expect(connections, hasLength(2));
        expect(connections[1].headers!['Authorization'], 'Bearer refreshed-token');
        verifyNever(() => mockApiClient.refreshAccessToken());
      });
    });

    test('a failed refresh backs off instead of reconnecting immediately', () {
      when(() => mockApiClient.refreshAccessToken()).thenAnswer((_) async => false);

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        connections[0].onError!(const SseFailure(type: SseFailureType.auth, statusCode: 401, message: 'nope'));
        async.flushMicrotasks();

        verify(() => mockApiClient.refreshAccessToken()).called(1);
        expect(connections, hasLength(1));

        // Refresh failed but a token is still present (e.g. a network blip),
        // so this should be a backoff retry, not a terminal stop.
        async.elapse(const Duration(seconds: 4));
        expect(connections, hasLength(1), reason: 'backoff floor is 5s');

        async.elapse(const Duration(seconds: 1));
        expect(connections, hasLength(2));
      });
    });

    test('stops for good after 3 consecutive 401s, leaving no timer or connection', () {
      when(() => mockApiClient.refreshAccessToken()).thenAnswer((_) async {
        currentToken = 'still-bad-token';
        return true;
      });

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        for (var i = 0; i < 3; i++) {
          expect(connections, hasLength(i + 1));
          connections[i].onError!(const SseFailure(type: SseFailureType.auth, statusCode: 401, message: 'nope'));
          async.flushMicrotasks();
          if (i < 2) {
            async.elapse(const Duration(seconds: 1));
          }
        }

        // The 3rd auth failure should give up rather than scheduling another
        // reconnect.
        async.elapse(const Duration(seconds: 60));

        expect(connections, hasLength(3), reason: 'no 4th connection attempt after giving up');
        expect(async.pendingTimers, isEmpty);
        expect(service.isConnected, isFalse);
        verify(() => mockApiClient.refreshAccessToken()).called(2);
      });
    });

    test('a terminal refresh failure (token cleared) stops without a backoff timer', () {
      when(() => mockApiClient.refreshAccessToken()).thenAnswer((_) async {
        currentToken = '';
        return false;
      });
      // After the failed refresh clears the token, the service checks
      // getToken() again to detect the terminal case.
      when(() => mockApiClient.getToken()).thenAnswer((_) async => currentToken.isEmpty ? null : currentToken);

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        connections[0].onError!(const SseFailure(type: SseFailureType.auth, statusCode: 401, message: 'nope'));
        async.flushMicrotasks();

        expect(async.pendingTimers, isEmpty);
        async.elapse(const Duration(seconds: 120));
        expect(connections, hasLength(1), reason: 'terminal logout must not reconnect');
      });
    });
  });

  group('non-auth failures', () {
    test('use exponential backoff clamped between 5 and 60 seconds', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        // 1st disconnect: 1<<0 = 1s, clamped up to the 5s floor.
        connections[0].onDone!();
        async.elapse(const Duration(seconds: 4));
        expect(connections, hasLength(1));
        async.elapse(const Duration(seconds: 1));
        expect(connections, hasLength(2));

        // 2nd disconnect: 1<<1 = 2s, still clamped to 5s.
        connections[1].onDone!();
        async.elapse(const Duration(seconds: 4));
        expect(connections, hasLength(2));
        async.elapse(const Duration(seconds: 1));
        expect(connections, hasLength(3));

        // 3rd disconnect: 1<<2 = 4s, still clamped to 5s.
        connections[2].onDone!();
        async.elapse(const Duration(seconds: 4));
        expect(connections, hasLength(3));
        async.elapse(const Duration(seconds: 1));
        expect(connections, hasLength(4));

        // 4th disconnect: 1<<3 = 8s -> no longer clamped.
        connections[3].onError!(const SseFailure(type: SseFailureType.other, message: 'boom'));
        async.elapse(const Duration(seconds: 7));
        expect(connections, hasLength(4));
        async.elapse(const Duration(seconds: 1));
        expect(connections, hasLength(5));
      });
    });

    test('gives up after exceeding the retry ceiling', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        // Drive enough consecutive disconnects to exceed the retryCount > 15
        // ceiling. Each one reconnects instantly-ish under fake time.
        for (var i = 0; i < 17; i++) {
          connections.last.onDone!();
          async.elapse(const Duration(seconds: 60));
        }

        expect(async.pendingTimers, isEmpty, reason: 'max retries exceeded should stop scheduling');
      });
    });
  });

  group('event handling', () {
    test('a JSON payload is forwarded to the repository', () {
      final payload = {
        'path': 'ps2/saves/game.sav',
        'system_id': 'ps2',
        'origin_device': 'OtherDevice',
        'hash': 'hash123',
        'size': 1024,
        'updated_at': 123456789,
      };

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        connections.single.onEvent!(SseEvent(data: json.encode(payload)));
        async.flushMicrotasks();

        verify(() => mockRepository.handleRemoteEvent(payload)).called(1);
      });
    });

    test('a test_notification payload is not forwarded to the repository', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();

        connections.single.onEvent!(const SseEvent(data: '{"type":"test_notification","message":"hi"}'));
        async.flushMicrotasks();

        verifyNever(() => mockRepository.handleRemoteEvent(any()));
      });
    });

    test('malformed data does not throw', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        expect(() => connections.single.onEvent!(const SseEvent(data: 'not json')), returnsNormally);
      });
    });
  });

  group('stopListening', () {
    test('leaves no timer or connection alive, even mid-connect or mid-backoff', () {
      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        final connection = connections.single;

        connection.onDone!();
        expect(async.pendingTimers, hasLength(1));

        service.stopListening();

        expect(async.pendingTimers, isEmpty);
        expect(connection.closed, isTrue);
        expect(service.isConnected, isFalse);

        // Even if the (already-superseded) backoff timer had fired anyway,
        // nothing should reconnect.
        async.elapse(const Duration(minutes: 5));
        expect(connections, hasLength(1));
      });
    });

    test('stopping while a connect is still awaiting the token refresh leaves nothing running', () {
      // Never resolves on its own during this test — we want to catch
      // stopListening() racing an in-flight startListening().
      final tokenCompleter = Completer<String?>();
      when(() => mockApiClient.getToken()).thenAnswer((_) => tokenCompleter.future);

      fakeAsync((async) {
        service.startListening();
        async.flushMicrotasks();
        expect(connections, isEmpty, reason: 'still awaiting the token');

        service.stopListening();
        tokenCompleter.complete('late-token');
        async.flushMicrotasks();

        expect(connections, isEmpty, reason: 'the superseded startListening must not connect');
      });
    });
  });
}
