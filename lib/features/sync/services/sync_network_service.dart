import 'dart:developer' as developer;
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../../core/services/api_client.dart';
import '../data/dart_native_crypto.dart';

class SyncNetworkService {
  final ApiClient _apiClient;
  static const _platform = MethodChannel('com.vaultsync.app/launcher');

  /// Test seam only. When set, replaces the real native/method-channel/desktop
  /// dispatch inside [_executeNative] with this function, so the 401-classify
  /// -> refresh -> retry-once logic below it can be exercised without a real
  /// device, platform channel, or network call. Left null in production.
  @visibleForTesting
  Future<dynamic> Function(String methodName, Map<String, dynamic> args)?
      debugNativeOverride;

  SyncNetworkService(this._apiClient);

  Future<dynamic> _executeNative(String methodName, Map<String, dynamic> args) async {
    final isDesktop = Platform.isLinux || Platform.isWindows || Platform.isMacOS;

    Future<dynamic> run() async {
      developer.log('SYNC NETWORK: Calling $methodName (RomM Key: ${args['rommKey'] != null})', name: 'VaultSync', level: 800);
      final override = debugNativeOverride;
      if (override != null) {
        return await override(methodName, args);
      }
      if (isDesktop) {
        if (methodName == 'uploadFileNative') {
          await DartNativeCrypto.uploadFileNative(args);
          return null;
        } else if (methodName == 'downloadFileNative') {
          await DartNativeCrypto.downloadFileNative(args);
          return true;
        }
        throw UnsupportedError('Method $methodName not supported natively.');
      } else {
        return await _platform.invokeMethod(methodName, args);
      }
    }

    try {
      return await run();
    } catch (e) {
      final errStr = e.toString();
      if (errStr.contains('HTTP 401')) {
        developer.log('SYNC NETWORK: Native 401 caught. Refreshing token and retrying...', name: 'VaultSync', level: 800);
        final success = await _apiClient.refreshAccessToken();
        if (success) {
          args['token'] = await _apiClient.getToken();
          try {
            return await run();
          } catch (retryError) {
             throw _mapNativeError(retryError);
          }
        }
        throw ApiException(401, "Session expired and could not be refreshed.");
      }
      throw _mapNativeError(e);
    }
  }

  Exception _mapNativeError(dynamic e) {
    final errStr = e.toString();
    if (errStr.contains('HTTP 403')) return ApiException(403, "Forbidden during native operation");
    if (errStr.contains('HTTP 401')) return ApiException(401, "Unauthorized during native operation");
    return e is Exception ? e : Exception(errStr);
  }

  int? _writeFormat;
  DateTime? _writeFormatAt;

  /// The block format the server wants uploads written in (GET /api/v1/crypto):
  /// 2 (NEOSYN2, authenticated) once none of the user's devices still runs an
  /// app that can only read 1. Asked at most every ten minutes. Any failure,
  /// including a server from before format 2, answers 1, which every server
  /// and every client reads.
  Future<int> writeFormat() async {
    final at = _writeFormatAt;
    if (_writeFormat != null && at != null &&
        DateTime.now().difference(at) < const Duration(minutes: 10)) {
      return _writeFormat!;
    }
    var format = 1;
    try {
      final status = await _apiClient.get('/api/v1/crypto');
      if (status['write_format'] == 2) format = 2;
    } catch (e) {
      developer.log('SYNC NETWORK: Could not ask the server for its block format, writing format 1',
          name: 'VaultSync', level: 800, error: e);
    }
    _writeFormat = format;
    _writeFormatAt = DateTime.now();
    return format;
  }

  /// [format] is the block format the hashes describe; the server only
  /// compares hashes of the format its copy is in.
  Future<List<String>> getBlockHashes(String path, String? masterKey, {int format = 1}) async {
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      return await DartNativeCrypto.calculateBlockHashes(path, masterKey: masterKey, format: format);
    } else {
      final String jsonResult = await _platform.invokeMethod('calculateBlockHashes', {'path': path, 'masterKey': masterKey, 'format': format});
      return List<String>.from(json.decode(jsonResult));
    }
  }

  /// Computes block hashes and the full-file hash in a single file read.
  Future<Map<String, dynamic>> getBlockHashesAndFileHash(String path, String? masterKey) async {
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      return await DartNativeCrypto.calculateBlockHashesAndHash(path, masterKey: masterKey);
    } else {
      final String jsonResult = await _platform.invokeMethod('calculateBlockHashesAndHash', {'path': path, 'masterKey': masterKey});
      final decoded = json.decode(jsonResult);
      return {
        'blockHashes': List<String>.from(decoded['blockHashes']),
        'fileHash': decoded['fileHash'] as String,
      };
    }
  }

  Future<void> uploadFile(
    String path,
    String remotePath, {
    required String systemId,
    required String relPath,
    required String deviceName,
    required Function(String, String, String, int?) onRecordSuccess,
    String? plainHash,
    List<String>? localBlockHashes,
    bool force = false,
    String? rommKey,
    String? rommUrl,
    String? rommApiKey,
    // Overrides the uploaded file's mtime-derived `updatedAt`. Used by the
    // RomM ingest path: the byte source is a throwaway temp file whose own
    // mtime means nothing — the timestamp that matters is RomM's
    // `romm_updated_at`, so the caller passes it in rather than us reading
    // whatever the OS just stamped the temp file with.
    int? updatedAtOverride,
  }) async {
    final Map? info = (Platform.isLinux || Platform.isWindows || Platform.isMacOS)
        ? await DartNativeCrypto.getFileInfo(path)
        : await _platform.invokeMapMethod('getFileInfo', {'uri': path});

    if (info == null) return;
    final int size = info['size'];
    final int updatedAt = updatedAtOverride ?? (info['lastModified'] ?? 0);

    final String hash = plainHash ?? (
      (Platform.isLinux || Platform.isWindows || Platform.isMacOS)
        ? await DartNativeCrypto.calculateHash(path)
        : (await _platform.invokeMethod<String>('calculateHash', {'path': path}) ?? 'unknown')
    );

    final masterKey = await _apiClient.getEncryptionKey();
    // Without the key the native uploader writes plaintext, and it does so
    // without a word. That is how 20 unencrypted blobs reached the server from
    // one device whose key had gone missing from secure storage — and worse,
    // a delta upload patched plaintext blocks over encrypted ones, leaving
    // files no device could download at all.
    //
    // The key is derived from the password at login, so a null here means the
    // session is broken, not that the user opted out of encryption. Refusing
    // is the safe answer: the file stays on the device, intact.
    if (masterKey == null) {
      throw Exception(
        'Master key unavailable — refusing to upload $remotePath unencrypted. '
        'Sign out and back in to re-derive it.',
      );
    }
    final baseUrl = await _apiClient.getBaseUrl();
    final token = await _apiClient.getToken();

    // Cached block hashes (localBlockHashes) are always format 1. In another
    // format they are recomputed: the server compares hashes only against a
    // copy in the same format, and reports every block missing otherwise, so
    // a file changing format is uploaded whole and never ends up half-and-half.
    final format = await writeFormat();
    List<int>? dirtyIndices;
    if (size > 1024 * 1024) {
      final List<String> hashes = (format == 1 ? localBlockHashes : null) ??
          await getBlockHashes(path, masterKey, format: format);

      try {
        final checkResult = await _apiClient.post('/api/v1/blocks/check',
            body: {'path': remotePath, 'blocks': hashes, 'format': format});
        final List missing = checkResult['missing'] ?? [];
        if (missing.isEmpty && !force) {
          onRecordSuccess(systemId, relPath, hash, updatedAt);
          return;
        }
        dirtyIndices = List<int>.from(missing);
      } catch (e) { developer.log('Delta check failed', name: 'VaultSync', level: 900, error: e); }
    }

    final uploadArgs = { 
      'url': '$baseUrl/api/v1/upload', 
      'token': token, 
      'masterKey': masterKey, 
      'remotePath': remotePath, 
      'uri': path, 
      'hash': hash, 
      'deviceName': deviceName, 
      'updatedAt': updatedAt, 
      'dirtyIndices': dirtyIndices,
      'format': format,
      'rommKey': rommKey,
      'rommUrl': rommUrl,
      'rommApiKey': rommApiKey
    };

    await _executeNative('uploadFileNative', uploadArgs);

    onRecordSuccess(systemId, relPath, hash, updatedAt);
  }

  Future<dynamic> downloadFile(
    String remotePath, 
    String localBasePath, 
    String relPath, {
    required String systemId, 
    required int fileSize, 
    required Function(String, String, String, int?) onRecordSuccess,
    String? remoteHash, 
    int? updatedAt, 
    dynamic serverBlocks, 
    String? localUri
  }) async {
    final baseUrl = await _apiClient.getBaseUrl();
    final token = await _apiClient.getToken();
    final masterKey = await _apiClient.getEncryptionKey();
    List<int>? patchIndices;
    
    if (localUri != null && serverBlocks != null) {
       try {
       final List<String> localHashes = await getBlockHashes(localUri, masterKey);
       final List remoteHashes = serverBlocks is String ? json.decode(serverBlocks) : serverBlocks;
       final dirty = <int>[];
       for (int i = 0; i < remoteHashes.length; i++) { if (i >= localHashes.length || localHashes[i] != remoteHashes[i]) { dirty.add(i); } }
       if (dirty.isNotEmpty && dirty.length < remoteHashes.length) { patchIndices = dirty; }
       } catch (e) {
         developer.log('Block Hash calculation failed for $localUri. Falling back to full download.', name: 'VaultSync', level: 900, error: e);
       }
    }
    
    final downloadUrl = (patchIndices != null) ? '$baseUrl/api/v1/blocks/download' : '$baseUrl/api/v1/download';

    final downloadArgs = { 
      'url': downloadUrl, 
      'token': token, 
      'masterKey': masterKey, 
      'remoteFilename': remotePath, 
      'uri': localBasePath, 
      'localFilename': relPath, 
      'updatedAt': updatedAt, 
      'patchIndices': patchIndices, 
      'fileSize': fileSize 
    };

    final result = await _executeNative('downloadFileNative', downloadArgs);
    if (remoteHash != null) {
        onRecordSuccess(systemId, relPath, remoteHash, updatedAt);
    }
    return result;
  }

  Future<dynamic> restoreVersion(
    String remotePath, 
    String versionId, 
    String localBasePath, 
    String relPath, 
    int fileSize
  ) async {
    final baseUrl = await _apiClient.getBaseUrl();
    final token = await _apiClient.getToken();
    final masterKey = await _apiClient.getEncryptionKey();

    final args = {
      'url': '$baseUrl/api/v1/versions/restore',
      'token': token,
      'masterKey': masterKey,
      'remoteFilename': remotePath,
      'versionId': versionId,
      'uri': localBasePath,
      'localFilename': relPath,
      'fileSize': fileSize
    };

    return await _executeNative('downloadFileNative', args);
  }
}
