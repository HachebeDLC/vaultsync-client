import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;
import '../../../core/crypto/block_cipher_v2.dart';

/// One Server-Sent Event, dispatched after a blank line per the SSE spec.
class SseEvent {
  final String? id;
  final String? event;
  final String data;

  const SseEvent({this.id, this.event, required this.data});

  @override
  String toString() => 'SseEvent(id: $id, event: $event, data: $data)';
}

/// Why an [SseConnection] gave up before or during a stream.
enum SseFailureType {
  /// The server responded 401 or 403 — the caller's token is invalid or
  /// expired and reconnecting with the same token will fail the same way.
  auth,

  /// Anything else: a non-2xx/non-401/403 status, a transport error, or an
  /// error on the stream itself.
  other,
}

/// A failure reported through the `onError` callback of [SseConnection.connect].
class SseFailure {
  final SseFailureType type;
  final int? statusCode;
  final String message;

  const SseFailure({required this.type, this.statusCode, required this.message});

  @override
  String toString() => 'SseFailure(type: $type, statusCode: $statusCode, message: $message)';
}

/// A single, cancellable Server-Sent Events connection.
///
/// This exists in place of the `flutter_client_sse` package, which never
/// inspects the HTTP status code: on a 401 it parses the JSON error body as
/// an SSE field, logs it, and retries on a static timer using the *same*
/// (expired) headers forever. This class instead surfaces the status code
/// to the caller and does no retrying of its own — reconnection policy
/// belongs entirely to whoever calls [connect].
abstract class SseConnection {
  factory SseConnection({http.Client? client}) = HttpSseConnection;

  /// Opens [url] with [headers] and starts delivering parsed events to
  /// [onEvent]. The returned future completes once the connection has either
  /// started streaming or failed — it does NOT wait for the stream to end.
  ///
  /// - A 200 response streams events until the server closes it, at which
  ///   point [onDone] fires exactly once.
  /// - A 401/403 response calls [onError] once with [SseFailureType.auth]
  ///   and never subscribes to the body as a stream.
  /// - Any other non-200 status, or a transport/stream error, calls
  ///   [onError] once with [SseFailureType.other].
  ///
  /// After [close] has been called, none of the callbacks fire again.
  Future<void> connect({
    required Uri url,
    required Map<String, String> headers,
    required void Function(SseEvent event) onEvent,
    required void Function(SseFailure failure) onError,
    required void Function() onDone,
  });

  /// Closes the underlying client/stream deterministically. Idempotent.
  void close();
}

class HttpSseConnection implements SseConnection {
  final http.Client _client;
  StreamSubscription<String>? _sub;
  bool _closed = false;

  HttpSseConnection({http.Client? client})
      : _client = client ?? CryptoCapabilityClient(http.Client());

  @override
  Future<void> connect({
    required Uri url,
    required Map<String, String> headers,
    required void Function(SseEvent event) onEvent,
    required void Function(SseFailure failure) onError,
    required void Function() onDone,
  }) async {
    if (_closed) return;

    http.StreamedResponse response;
    try {
      final request = http.Request('GET', url);
      request.headers.addAll(headers);
      response = await _client.send(request);
    } catch (e) {
      if (_closed) return;
      onError(SseFailure(type: SseFailureType.other, message: e.toString()));
      return;
    }

    if (_closed) return;

    if (response.statusCode == 401 || response.statusCode == 403) {
      unawaited(response.stream.drain<void>().catchError((_) {}));
      onError(SseFailure(
        type: SseFailureType.auth,
        statusCode: response.statusCode,
        message: 'Authentication failed (HTTP ${response.statusCode})',
      ));
      return;
    }

    if (response.statusCode != 200) {
      unawaited(response.stream.drain<void>().catchError((_) {}));
      onError(SseFailure(
        type: SseFailureType.other,
        statusCode: response.statusCode,
        message: 'Unexpected status HTTP ${response.statusCode}',
      ));
      return;
    }

    final parser = SseEventParser();
    _sub = response.stream.transform(utf8.decoder).transform(const LineSplitter()).listen(
      (line) {
        if (_closed) return;
        final event = parser.feed(line);
        if (event != null) onEvent(event);
      },
      onError: (Object e) {
        if (_closed) return;
        onError(SseFailure(type: SseFailureType.other, message: e.toString()));
      },
      onDone: () {
        if (_closed) return;
        onDone();
      },
      cancelOnError: true,
    );
  }

  @override
  void close() {
    if (_closed) return;
    _closed = true;
    _sub?.cancel();
    _sub = null;
    _client.close();
  }
}

/// Incremental SSE line parser, per the WHATWG "Server-Sent Events" spec:
/// https://html.spec.whatwg.org/multipage/server-sent-events.html#event-stream-interpretation
///
/// Feed it lines one at a time (already split on CR, LF, or CR+LF, with the
/// terminator itself removed — exactly what `LineSplitter` produces). A
/// blank line dispatches the event assembled so far, if anything was fed
/// since the last dispatch; [feed] returns that event, otherwise null.
class SseEventParser {
  final StringBuffer _data = StringBuffer();
  String? _event;
  String? _id;
  bool _hasContent = false;

  SseEvent? feed(String line) {
    if (line.isEmpty) {
      if (!_hasContent) return null;
      final rawData = _data.toString();
      final event = SseEvent(
        id: _id,
        event: _event,
        // Each `data:` line appended a trailing "\n"; the spec has the final
        // one stripped before dispatch.
        data: rawData.endsWith('\n') ? rawData.substring(0, rawData.length - 1) : rawData,
      );
      _data.clear();
      _event = null;
      _id = null;
      _hasContent = false;
      return event;
    }

    // Comment line — used for keep-alives, always ignored.
    if (line.startsWith(':')) return null;

    final colonIndex = line.indexOf(':');
    final String field;
    String value;
    if (colonIndex == -1) {
      field = line;
      value = '';
    } else {
      field = line.substring(0, colonIndex);
      value = line.substring(colonIndex + 1);
      if (value.startsWith(' ')) value = value.substring(1);
    }

    switch (field) {
      case 'event':
        _event = value;
        _hasContent = true;
        break;
      case 'data':
        _data.write(value);
        _data.write('\n');
        _hasContent = true;
        break;
      case 'id':
        // A NUL byte would normally be rejected here; not worth guarding
        // against for our server, which never sends one.
        _id = value;
        _hasContent = true;
        break;
      case 'retry':
        // No internal reconnection policy — the caller owns backoff, so
        // there is nothing to apply this to. Parsed (and thus not treated
        // as an unknown field) purely for spec conformance.
        break;
      default:
        // Unknown field: ignored per spec.
        break;
    }
    return null;
  }
}
