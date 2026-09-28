import 'dart:async';
import 'dart:convert';
import 'dart:developer' as developer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/api_client.dart';
import '../../../core/services/api_client_provider.dart';
import '../data/sync_repository.dart';
import 'romm_ingest_service.dart';
import 'sse_connection.dart';
import 'sync_service.dart';
import 'system_path_service.dart';

final syncEventServiceProvider = Provider<SyncEventService>((ref) {
  final apiClient = ref.watch(apiClientProvider);
  final repository = ref.watch(syncRepositoryProvider);
  return SyncEventService(apiClient, repository, ref);
});

/// Factory for the connection object used by each connect attempt. Tests
/// inject a fake to drive [SyncEventService] without real HTTP.
typedef SseConnectionFactory = SseConnection Function();

class SyncEventService {
  /// How long to wait for the burst to settle before syncing. A single save
  /// closing an emulator produces several file events back to back, and each
  /// one would otherwise start its own scan of the same folder.
  static const coalesceWindow = Duration(seconds: 4);

  final ApiClient _apiClient;
  final SyncRepository _repository;
  final Ref? _ref;
  final SseConnectionFactory _connectionFactory;

  SseConnection? _connection;
  bool _isConnected = false;
  int _retryCount = 0;
  int _consecutive401s = 0;
  Timer? _reconnectTimer;

  /// Bumped on every [startListening] and [stopListening] call. Callbacks
  /// from a connection capture the generation they were started with and
  /// become no-ops once it goes stale — this is what makes "start again"
  /// and "stop" deterministically kill any earlier connection or in-flight
  /// connect attempt, instead of letting it resurrect itself later.
  int _generation = 0;

  /// Systems touched by events since the last flush, and the timer that will
  /// drain them. Kept as a set so a burst of 40 file events over 6 systems
  /// costs 6 syncs, not 40.
  final Set<String> _pendingSystems = {};
  Timer? _coalesceTimer;
  bool _flushing = false;

  SyncEventService(this._apiClient, this._repository, [this._ref, SseConnectionFactory? connectionFactory])
      : _connectionFactory = connectionFactory ?? (() => SseConnection());

  bool get isConnected => _isConnected;

  Future<void> startListening() async {
    // Starting again always wins: kill any pending reconnect timer and any
    // existing (or in-flight) connection first, so there is never more than
    // one live attempt.
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    _closeConnection();
    _generation++;
    final gen = _generation;

    // Fetch the current token for this connect. We deliberately do NOT force
    // a refresh here: on an auth failure, _handle401 refreshes exactly once
    // and only then schedules this method again, by which point getToken()
    // already returns the new value. Refreshing unconditionally on every
    // call (including plain login/resume) would mean two refresh calls for
    // every 401 — one here, one in _handle401 — which is both wasteful and
    // makes "refresh happened exactly once" impossible to guarantee.
    String? baseUrl = await _apiClient.getBaseUrl();
    final token = await _apiClient.getToken();
    if (token == null || baseUrl == null) {
      developer.log('SSE: No token or base URL. Cannot start listener.', name: 'VaultSync', level: 900);
      return;
    }
    if (gen != _generation) return;

    // Robust URL Joining
    if (baseUrl.endsWith('/')) {
      baseUrl = baseUrl.substring(0, baseUrl.length - 1);
    }

    // Ensure we don't double up /api/v1 if the user already has it in their settings
    String finalUrl = baseUrl;
    if (!finalUrl.contains('/api/v1')) {
      finalUrl = '$finalUrl/api/v1';
    }

    final deviceName = await _repository.getDeviceNameInternal();
    final url = '$finalUrl/events?device_name=${Uri.encodeComponent(deviceName)}';
    if (gen != _generation) return;

    developer.log('SSE: Connecting to $url', name: 'VaultSync', level: 800);

    final connection = _connectionFactory();
    if (gen != _generation) {
      connection.close();
      return;
    }
    _connection = connection;

    try {
      await connection.connect(
        url: Uri.parse(url),
        headers: {
          "Authorization": "Bearer $token",
          "Accept": "text/event-stream",
          "Cache-Control": "no-cache",
        },
        onEvent: (event) {
          if (gen != _generation) return;
          if (!_isConnected) {
            developer.log('SSE: Connected', name: 'VaultSync', level: 800);
            _isConnected = true;
            _retryCount = 0;
            _consecutive401s = 0;
          }
          if (event.data.isNotEmpty) {
            _handleEvent(event.data);
          }
        },
        onError: (failure) {
          if (gen != _generation) return;
          if (failure.type == SseFailureType.auth) {
            developer.log('SSE: Auth failure (${failure.statusCode})', name: 'VaultSync', level: 900);
            _handle401();
          } else {
            developer.log('SSE Error: ${failure.message}', name: 'VaultSync', level: 900);
            _handleDisconnect();
          }
        },
        onDone: () {
          if (gen != _generation) return;
          developer.log('SSE Stream closed', name: 'VaultSync', level: 800);
          _handleDisconnect();
        },
      );
    } catch (e) {
      if (gen != _generation) return;
      developer.log('SSE Connection failed', name: 'VaultSync', level: 1000, error: e);
      _handleDisconnect();
      return;
    }

    // The connect attempt itself may have been superseded (e.g. stopListening
    // ran while we were awaiting the response headers) — leave nothing open.
    if (gen != _generation) {
      connection.close();
      if (identical(_connection, connection)) _connection = null;
    }
  }

  void _closeConnection() {
    _connection?.close();
    _connection = null;
    _isConnected = false;
  }

  void _handleDisconnect() {
    _closeConnection();

    if (_retryCount > 15) {
      developer.log('SSE: Max retries exceeded. Manual sync required.', name: 'VaultSync', level: 900);
      return;
    }

    final delay = Duration(seconds: (1 << _retryCount).clamp(5, 60));
    _retryCount++;

    developer.log('SSE: Reconnecting in ${delay.inSeconds}s', name: 'VaultSync', level: 800);
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(delay, () => startListening());
  }

  Future<void> _handleEvent(String data) async {
    try {
      final Map<String, dynamic> payload = json.decode(data);
      if (payload['type'] == 'test_notification') {
        developer.log('SSE TEST: ${payload['message']}', name: 'VaultSync', level: 800);
        return;
      }
      if (payload['type'] == 'romm_save_newer') {
        // The server re-sends this every 10 minutes while its copy stays
        // older than RomM's, so handling must be idempotent — RommIngestService
        // dedupes in-flight (path, romm_updated_at) pairs itself.
        developer.log('SSE: RomM save newer than vault copy: ${payload['path']}', name: 'VaultSync', level: 800);
        try {
          final ingestService = _ref?.read(rommIngestServiceProvider);
          if (ingestService == null) {
            developer.log('SSE: No RommIngestService available — cannot ingest ${payload['path']}',
                name: 'VaultSync', level: 900);
            return;
          }
          final ingested = await ingestService.ingest(payload);
          final systemId = payload['system_id'];
          // A normal per-system sync downloads the just-uploaded server copy
          // into the local folder with its existing path resolution and
          // conflict handling — this handler never writes local files itself.
          if (ingested && systemId is String) {
            _scheduleSync(systemId);
          }
        } catch (e, stack) {
          developer.log('SSE: romm_save_newer handling failed for ${payload['path']}',
              name: 'VaultSync', level: 1000, error: e, stackTrace: stack);
        }
        return;
      }
      developer.log('SSE EVENT: ${payload['path']}', name: 'VaultSync', level: 800);
      _repository.handleRemoteEvent(payload).then((systemId) {
        if (systemId != null) _scheduleSync(systemId);
      });
    } catch (e) {
      developer.log('SSE: Parse Error', name: 'VaultSync', level: 900, error: e);
    }
  }

  /// Queues [systemId] for a real sync once the event burst settles.
  void _scheduleSync(String systemId) {
    _pendingSystems.add(systemId);
    _coalesceTimer?.cancel();
    _coalesceTimer = Timer(coalesceWindow, _flushPendingSystems);
  }

  /// Runs a normal per-system sync for everything the events touched.
  ///
  /// Going through [SyncService.syncSpecificSystem] rather than resolving paths
  /// here is the point: it scans first, so path resolution has the real file
  /// list to work from, and it drains the transfer queue when it finishes.
  Future<void> _flushPendingSystems() async {
    if (_flushing || _pendingSystems.isEmpty) return;
    final systems = _pendingSystems.toList();
    _pendingSystems.clear();
    _flushing = true;

    try {
      final syncService = _ref?.read(syncServiceProvider);
      final pathService = _ref?.read(systemPathServiceProvider);
      if (syncService == null || pathService == null) {
        developer.log('SSE: No providers available to sync ${systems.join(", ")}',
            name: 'VaultSync', level: 900);
        return;
      }
      for (final systemId in systems) {
        try {
          final localPath = await pathService.getEffectivePath(systemId);
          developer.log('SSE: Syncing $systemId after remote change',
              name: 'VaultSync', level: 800);
          await syncService.syncSpecificSystem(systemId, localPath, isBackground: true);
        } catch (e) {
          // One bad system must not stop the others.
          developer.log('SSE: Sync failed for $systemId',
              name: 'VaultSync', level: 1000, error: e);
        }
      }
    } finally {
      _flushing = false;
      // Events that arrived while we were syncing still need a pass.
      if (_pendingSystems.isNotEmpty) {
        _coalesceTimer?.cancel();
        _coalesceTimer = Timer(coalesceWindow, _flushPendingSystems);
      }
    }
  }

  Future<void> _handle401() async {
    _closeConnection();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;

    _consecutive401s++;
    developer.log('SSE: Token expired (consecutive 401s: $_consecutive401s) — attempting refresh', name: 'VaultSync', level: 900);

    // Give up after 3 consecutive 401s — refresh isn't helping
    if (_consecutive401s >= 3) {
      developer.log('SSE: Persistent 401 after $_consecutive401s attempts. Stopping event listener. Manual sync required.', name: 'VaultSync', level: 1000);
      _consecutive401s = 0;
      return;
    }

    final refreshed = await _apiClient.refreshAccessToken();

    if (refreshed) {
      developer.log('SSE: Token refreshed, reconnecting', name: 'VaultSync', level: 800);
      _retryCount = 0;
      // Use a small delay to ensure the server-side Redis/listener is ready for a new connection
      _reconnectTimer = Timer(const Duration(seconds: 1), () => startListening());
    } else {
      // If refresh failed, check if it was a terminal failure (token cleared)
      final token = await _apiClient.getToken();
      if (token == null) {
        developer.log('SSE: Session is terminal (logged out). Stopping event listener.', name: 'VaultSync', level: 1000);
        _consecutive401s = 0;
        return;
      }

      // If we still have a token but refresh failed (e.g. network error), do a backoff retry
      developer.log('SSE: Token refresh failed (possibly network). Backing off.', name: 'VaultSync', level: 900);
      _handleDisconnect();
    }
  }

  void stopListening() {
    _coalesceTimer?.cancel();
    _pendingSystems.clear();
    _reconnectTimer?.cancel();
    _reconnectTimer = null;
    // Invalidate any in-flight connect() (e.g. still awaiting a token
    // refresh or the response headers) so it cannot resurrect a connection
    // after we've torn everything down here.
    _generation++;
    _closeConnection();
    developer.log('SSE: Listener stopped', name: 'VaultSync', level: 800);
  }
}
