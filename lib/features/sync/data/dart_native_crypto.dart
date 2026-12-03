import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:pointycastle/export.dart' hide Digest;

import '../../../core/crypto/block_cipher_v2.dart';

/// Block encryption and delta-sync block hashing in Dart (desktop).
///
/// Reads both block formats: 1 (NEOSYNC, AES-256-CBC) and 2 (NEOSYN2,
/// AES-256-GCM, see [BlockCipherV2]). Writes the format it is given, which is
/// the one the server asks for.
class DartNativeCrypto {
  static const int smallBlockSize = 256 * 1024;
  static const int largeBlockSize = 1024 * 1024;
  static const int blockThreshold = 10 * 1024 * 1024;
  static const int ivSize = 16;
  static const int paddingSize = 16;
  static const String magicHeader = 'NEOSYNC';
  static const int overhead = 7 + ivSize + paddingSize;

  static int getBlockSize(int fileSize) =>
      fileSize >= blockThreshold ? largeBlockSize : smallBlockSize;

  /// Size of one full encrypted block in block [format] 1 (NEOSYNC, CBC) or
  /// 2 (NEOSYN2, GCM: see [BlockCipherV2]).
  static int getEncryptedBlockSize(int fileSize, [int format = 1]) =>
      getBlockSize(fileSize) +
      (format == 2 ? BlockCipherV2.overhead : overhead);

  /// Encrypts one block in [format]; [index] is its position in the file.
  static Uint8List encryptBlock(
      List<int> plaintext, Uint8List keyBytes, int index, int format) {
    if (format == 2) return BlockCipherV2(keyBytes).encrypt(plaintext, index);
    final iv = _generateDeterministicIV(plaintext);
    final cipher = PaddedBlockCipher('AES/CBC/PKCS7')
      ..init(
          true,
          PaddedBlockCipherParameters(
              ParametersWithIV(KeyParameter(keyBytes), iv), null));
    final encryptedBytes = cipher.process(Uint8List.fromList(plaintext));
    return (BytesBuilder(copy: false)
          ..add(_magicBytes)
          ..add(iv)
          ..add(encryptedBytes))
        .toBytes();
  }

  static final _magicBytes = utf8.encode(magicHeader);

  static Uint8List _generateDeterministicIV(List<int> data) {
    final hash = md5.convert(data);
    return Uint8List.fromList(hash.bytes);
  }

  /// Returns standard file metadata (size and lastModified) for a given local path.
  static Future<Map<String, dynamic>?> getFileInfo(String path) async {
    final file = File(path);
    if (!await file.exists()) return null;
    final stat = await file.stat();
    return {
      'size': stat.size,
      'lastModified': stat.modified.millisecondsSinceEpoch,
    };
  }

  /// Computes a full-file SHA-256 hash for identification purposes.
  static Future<String> calculateHash(String path) async {
    final file = File(path);
    final firstHash = await sha256.bind(file.openRead()).first;
    // The Kotlin engine accidentally computes a double-hash for the full file:
    // cryptoEngine.calculateHash(digest.digest(), digest.digest().size)
    // We must replicate this exactly so Desktop matches the server's stored hashes.
    final secondHash = sha256.convert(firstHash.bytes);
    return secondHash.toString();
  }

  /// Computes a list of SHA-256 hashes for every 1MB block of the file.
  /// If `masterKey` is provided, hashes are computed over the encrypted blocks.
  /// [format] is the block format the hashes describe (1 or 2): the server
  /// only compares hashes of the format its copy is in.
  static Future<List<String>> calculateBlockHashes(String path,
      {String? masterKey, int format = 1}) async {
    final file = File(path);
    final raf = await file.open(mode: FileMode.read);
    final length = await raf.length();
    final blockSize = getBlockSize(length);
    final hashes = <String>[];

    Uint8List? keyBytes;
    if (masterKey != null) {
      final decoded = base64Url.decode(masterKey);
      keyBytes = Uint8List.fromList(decoded.sublist(0, 32));
    }

    int offset = 0;
    while (offset < length) {
      await raf.setPosition(offset);
      final buffer = await raf.read(blockSize);
      if (buffer.isEmpty) break;

      if (keyBytes != null) {
        hashes.add(sha256
            .convert(encryptBlock(buffer, keyBytes, hashes.length, format))
            .toString());
      } else {
        hashes.add(sha256.convert(buffer).toString());
      }

      offset += buffer.length;
    }
    await raf.close();
    return hashes;
  }

  /// Computes both block hashes and the full-file double-SHA-256 in a single pass.
  /// Eliminates the second file read that [calculateHash] would require separately.
  static Future<Map<String, dynamic>> calculateBlockHashesAndHash(String path,
      {String? masterKey, int format = 1}) async {
    final file = File(path);
    final raf = await file.open(mode: FileMode.read);
    final length = await raf.length();
    final blockSize = getBlockSize(length);
    final hashes = <String>[];

    Uint8List? keyBytes;
    if (masterKey != null) {
      final decoded = base64Url.decode(masterKey);
      keyBytes = Uint8List.fromList(decoded.sublist(0, 32));
    }

    // Running digest for the full-file hash (first pass of double-SHA-256)
    Digest? firstHashResult;
    final digestSink = ChunkedConversionSink<Digest>.withCallback(
      (chunks) => firstHashResult = chunks.single,
    );
    final fileHashInput = sha256.startChunkedConversion(digestSink);

    int offset = 0;
    while (offset < length) {
      await raf.setPosition(offset);
      final buffer = await raf.read(blockSize);
      if (buffer.isEmpty) break;

      // Feed raw bytes into the running file digest
      fileHashInput.add(buffer);

      if (keyBytes != null) {
        hashes.add(sha256
            .convert(encryptBlock(buffer, keyBytes, hashes.length, format))
            .toString());
      } else {
        hashes.add(sha256.convert(buffer).toString());
      }

      offset += buffer.length;
    }
    await raf.close();

    // Double-hash: SHA-256(SHA-256(file_bytes)) — matches Kotlin behavior
    fileHashInput.close();
    final doubleHash = sha256.convert(firstHashResult!.bytes);

    return {
      'blockHashes': hashes,
      'fileHash': doubleHash.toString(),
    };
  }

  /// Orchestrates a high-speed multi-threaded block upload of a file to the server.
  static Future<void> uploadFileNative(Map<String, dynamic> args) async {
    final url = args['url'] as String;
    final token = args['token'] as String?;
    final masterKey = args['masterKey'] as String?;
    final remotePath = args['remotePath'] as String;
    final uriStr = args['uri'] as String;
    final hash = args['hash'] as String;
    final deviceName = args['deviceName'] as String? ?? 'Linux';
    final updatedAt = args['updatedAt'] as int? ?? 0;
    final dirtyIndices = (args['dirtyIndices'] as List?)?.cast<int>();
    // Block format the server asked for (GET /api/v1/crypto); 1 when absent.
    final format = args['format'] as int? ?? 1;

    final file = File(uriStr);
    final fileSize = await file.length();
    final blockSize = getBlockSize(fileSize);
    final encryptedBlockSize = getEncryptedBlockSize(fileSize, format);
    final totalBlocks =
        fileSize == 0 ? 1 : ((fileSize + blockSize - 1) ~/ blockSize);
    final indicesToSync = dirtyIndices ?? List.generate(totalBlocks, (i) => i);

    final raf = await file.open(mode: FileMode.read);

    Uint8List? keyBytes;
    if (masterKey != null) {
      final decoded = base64Url.decode(masterKey);
      keyBytes = Uint8List.fromList(decoded.sublist(0, 32));
    }

    final client = CryptoCapabilityClient(http.Client());
    try {
      for (int i = 0; i < indicesToSync.length; i += 4) {
        final batch = indicesToSync.skip(i).take(4).toList();
        final futures = <Future<void>>[];

        for (final index in batch) {
          final offset = index * blockSize;
          await raf.setPosition(offset);
          final blockData = await raf.read(blockSize);

          futures.add(() async {
            List<int> uploadData;

            if (keyBytes != null && blockData.isNotEmpty) {
              uploadData = encryptBlock(blockData, keyBytes, index, format);
            } else {
              uploadData = blockData;
            }

            final encryptedOffset = index * encryptedBlockSize;

            final request = http.Request('POST', Uri.parse(url));
            if (token != null) {
              request.headers['Authorization'] = 'Bearer $token';
            }
            request.headers['x-vaultsync-path'] = remotePath;
            request.headers['x-vaultsync-index'] = index.toString();
            request.headers['x-vaultsync-offset'] = encryptedOffset.toString();
            request.headers['Content-Type'] = 'application/octet-stream';
            request.bodyBytes = uploadData;

            final response = await client.send(request);
            if (response.statusCode != 200) {
              throw Exception('Block $index: HTTP ${response.statusCode}');
            }
            // Read stream to release connection
            await response.stream.drain();
          }());
        }
        await Future.wait(futures);
      }
    } finally {
      await raf.close();
      client.close();
    }

    final rommKey = args['rommKey'] as String?;
    final rommUrl = args['rommUrl'] as String?;
    final rommApiKey = args['rommApiKey'] as String?;
    final finalizeUrl = url.endsWith('/') ? '${url}finalize' : '$url/finalize';
    final finReq = http.Request('POST', Uri.parse(finalizeUrl));
    if (token != null) finReq.headers['Authorization'] = 'Bearer $token';
    if (rommKey != null) finReq.headers['x-vaultsync-romm-key'] = rommKey;
    if (rommUrl != null && rommUrl.isNotEmpty) {
      finReq.headers['x-romm-url'] = rommUrl;
    }
    if (rommApiKey != null && rommApiKey.isNotEmpty) {
      finReq.headers['x-romm-api-key'] = rommApiKey;
    }
    finReq.headers['Content-Type'] = 'application/json';
    finReq.body = json.encode({
      'path': remotePath,
      'hash': hash,
      'size': fileSize,
      'updated_at': updatedAt,
      'device_name': deviceName,
    });
    finReq.headers[cryptoCapabilityHeader] = cryptoCapability;
    final finRes = await finReq.send();
    if (finRes.statusCode != 200) {
      throw Exception('Finalization failed: HTTP ${finRes.statusCode}');
    }
  }

  static bool _isSafeRelativePath(String path) {
    if (path.isEmpty ||
        path.startsWith('/') ||
        path.startsWith(r'\') ||
        path.endsWith('/') ||
        path.contains(r'\')) {
      return false;
    }
    return path.split('/').every(
        (segment) => segment.isNotEmpty && segment != '.' && segment != '..');
  }

  /// Performs a chunked, streaming download and decryption of a file from the server.
  static Future<void> downloadFileNative(Map<String, dynamic> args) async {
    final url = args['url'] as String;
    final token = args['token'] as String?;
    final masterKey = args['masterKey'] as String?;
    final remoteFilename = args['remoteFilename'] as String;
    final uriStr = args['uri'] as String;
    final localFilename = args['localFilename'] as String;
    final patchIndices = (args['patchIndices'] as List?)?.cast<int>();
    final versionId = args['versionId'] as String?;
    final updatedAt = args['updatedAt'] as int?;
    final rawFileSize = args['fileSize'];
    if (rawFileSize is! num) throw Exception('fileSize is missing');
    final fileSize = rawFileSize.toInt();
    if (fileSize < 0) throw Exception('fileSize cannot be negative');
    final blockSize = getBlockSize(fileSize);
    if (!_isSafeRelativePath(localFilename)) {
      throw Exception('Invalid relative path');
    }

    Uint8List? keyBytes;
    if (masterKey != null) {
      final decoded = base64Url.decode(masterKey);
      keyBytes = Uint8List.fromList(decoded.sublist(0, 32));
    }

    final reqBody = <String, dynamic>{'path': remoteFilename};
    if (patchIndices != null) {
      reqBody['indices'] = patchIndices;
    } else if (versionId != null) {
      reqBody['version_id'] = versionId;
    } else {
      reqBody['filename'] = remoteFilename;
    }

    final request = http.Request('POST', Uri.parse(url));
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    request.headers['Content-Type'] = 'application/json';
    request.headers['Connection'] = 'close';
    request.headers[cryptoCapabilityHeader] = cryptoCapability;
    request.body = json.encode(reqBody);

    final response = await request.send().timeout(const Duration(seconds: 30));
    if (response.statusCode != 200) {
      throw Exception('Download failed: HTTP ${response.statusCode}');
    }

    // Auto-detect if server returned a plaintext file (e.g. ingested from RomM)
    final isEncryptedHeader =
        response.headers['x-vaultsync-encrypted'] == 'true';
    if (!isEncryptedHeader) {
      keyBytes = null; // Do not attempt to decrypt
    }
    // The stream's block size depends on the stored blob's format. Servers
    // from before format 2 don't send the header, and only store format 1.
    final format =
        int.tryParse(response.headers['x-vaultsync-format'] ?? '') ?? 1;
    final encryptedBlockSize = getEncryptedBlockSize(fileSize, format);

    final targetPath = '$uriStr/$localFilename';
    final file = File(targetPath);

    final parentDir = file.parent.path;
    if (!await file.parent.exists()) {
      if (Platform.isLinux) {
        // Use mkdir -p instead of Dart's create(recursive: true) because EmuDeck
        // uses symlinks whose targets may not yet exist — Dart fails there; mkdir -p handles it.
        final mkResult = await Process.run('mkdir', ['-p', parentDir]);
        if (mkResult.exitCode != 0) {
          throw Exception('Failed to create $parentDir: ${mkResult.stderr}');
        }
      } else {
        await file.parent.create(recursive: true);
      }
    }

    final suffix = DateTime.now().microsecondsSinceEpoch;
    final tmpFile = File('$targetPath.vstmp.$suffix');
    final rollbackFile = File('$targetPath.vsrollback.$suffix');
    RandomAccessFile? raf;
    try {
      final destinationExists = await file.exists();
      if (patchIndices != null) {
        if (!destinationExists) {
          throw Exception('Refusing to patch missing file: $localFilename');
        }
        await file.copy(tmpFile.path);
      }

      raf = await tmpFile.open(
        mode: patchIndices != null ? FileMode.writeOnly : FileMode.write,
      );
      final expectedBlockSize =
          keyBytes != null ? encryptedBlockSize : blockSize;
      await processDownloadStream(
        response.stream.timeout(const Duration(seconds: 60)),
        raf,
        keyBytes,
        patchIndices,
        expectedBlockSize,
        blockSize,
      );
      await raf.close();
      raf = null;

      final downloadedSize = await tmpFile.length();
      if (downloadedSize != fileSize) {
        throw Exception(
          'Incomplete download for $localFilename: expected $fileSize bytes, got $downloadedSize',
        );
      }
      if (updatedAt != null) {
        await tmpFile.setLastModified(
          DateTime.fromMillisecondsSinceEpoch(updatedAt),
        );
      }

      if (destinationExists) {
        await file.rename(rollbackFile.path);
      }
      try {
        await tmpFile.rename(file.path);
      } catch (_) {
        if (await rollbackFile.exists() && !await file.exists()) {
          await rollbackFile.rename(file.path);
        }
        rethrow;
      }
      if (await rollbackFile.exists()) {
        try {
          await rollbackFile.delete();
        } catch (_) {
          // A stale rollback file is safer than deleting the only known-good copy.
        }
      }
    } catch (_) {
      try {
        await raf?.close();
      } catch (_) {}
      if (await tmpFile.exists()) {
        try {
          await tmpFile.delete();
        } catch (_) {}
      }
      if (await rollbackFile.exists() && !await file.exists()) {
        await rollbackFile.rename(file.path);
      }
      rethrow;
    }
  }

  static Future<void> processDownloadStream(
      Stream<List<int>> stream,
      RandomAccessFile raf,
      Uint8List? keyBytes,
      List<int>? patchIndices,
      int expectedBlockSize,
      int blockSize) async {
    int currentIdx = 0;
    final ringBuffer = Uint8List(expectedBlockSize * 2);
    int bufferLen = 0;

    PaddedBlockCipher? cipher;
    if (keyBytes != null) {
      cipher = PaddedBlockCipher("AES/CBC/PKCS7");
    }

    await for (final chunk in stream) {
      int chunkOffset = 0;
      while (chunkOffset < chunk.length) {
        final spaceAvailable = ringBuffer.length - bufferLen;
        if (spaceAvailable == 0) throw Exception("Buffer overflow");

        final toCopy = (chunk.length - chunkOffset) < spaceAvailable
            ? (chunk.length - chunkOffset)
            : spaceAvailable;
        ringBuffer.setRange(bufferLen, bufferLen + toCopy,
            chunk.sublist(chunkOffset, chunkOffset + toCopy));
        bufferLen += toCopy;
        chunkOffset += toCopy;

        while (bufferLen >= expectedBlockSize) {
          final currentChunk =
              Uint8List.view(ringBuffer.buffer, 0, expectedBlockSize);
          final blockIndex =
              patchIndices != null ? patchIndices[currentIdx] : currentIdx;
          List<int> decryptedData =
              _decryptBlock(currentChunk, keyBytes, cipher, blockIndex);

          await raf.setPosition(blockIndex * blockSize);
          await raf.writeFrom(decryptedData);
          currentIdx++;

          final remaining = bufferLen - expectedBlockSize;
          if (remaining > 0) {
            ringBuffer.setRange(0, remaining, ringBuffer, expectedBlockSize);
          }
          bufferLen = remaining;
        }
      }
    }

    if (bufferLen > 0) {
      final currentChunk = Uint8List.view(ringBuffer.buffer, 0, bufferLen);
      final blockIndex =
          patchIndices != null ? patchIndices[currentIdx] : currentIdx;
      List<int> decryptedData =
          _decryptBlock(currentChunk, keyBytes, cipher, blockIndex);
      await raf.setPosition(blockIndex * blockSize);
      await raf.writeFrom(decryptedData);
      currentIdx++;
    }
    if (patchIndices != null && currentIdx != patchIndices.length) {
      throw Exception(
        'Incomplete patch download: received $currentIdx of ${patchIndices.length} blocks',
      );
    }
  }

  /// Test seam for [_decryptBlock]. The guard it carries is the difference
  /// between a loud failure and months of silent corruption, so it is worth
  /// pinning directly rather than through a whole download.
  @visibleForTesting
  static List<int> decryptBlockForTest(Uint8List block, Uint8List? keyBytes,
          [int index = 0]) =>
      _decryptBlock(block, keyBytes, null, index);

  static List<int> _decryptBlock(Uint8List currentChunk, Uint8List? keyBytes,
      [PaddedBlockCipher? cipher, int index = 0]) {
    if (keyBytes != null && BlockCipherV2.isV2(currentChunk)) {
      return BlockCipherV2(keyBytes).decrypt(currentChunk, index);
    }
    if (keyBytes != null) {
      // A key is only supplied when the server answered
      // `x-vaultsync-encrypted: true`, so every block must carry the magic.
      //
      // Copying the block through unchanged here turned a missing master key
      // into silent corruption: raw ciphertext written to disk as if it were
      // the save. See CryptoEngine.decryptBlock for the same guard on Android
      // and for what it cost before it was added.
      const minimumBlock = 7 + 16 + 16; // magic + IV + one padded AES block
      if (currentChunk.length < minimumBlock) {
        throw Exception(
          'Encrypted block too short: got ${currentChunk.length} bytes, need at '
          'least $minimumBlock. The stream is not VaultSync ciphertext.',
        );
      }
      bool match = true;
      for (int i = 0; i < 7; i++) {
        if (currentChunk[i] != _magicBytes[i]) {
          match = false;
          break;
        }
      }
      if (!match) {
        throw Exception(
          'Missing $magicHeader header on an encrypted block. Either the master '
          'key is absent — sign out and back in to re-derive it — or the stored '
          'file mixes encrypted and plaintext blocks.',
        );
      }

      final iv = Uint8List.fromList(currentChunk.sublist(7, 7 + 16));
      final ciphertext = Uint8List.fromList(currentChunk.sublist(7 + 16));

      final useCipher = cipher ?? PaddedBlockCipher("AES/CBC/PKCS7");
      useCipher.init(
          false,
          PaddedBlockCipherParameters(
              ParametersWithIV(KeyParameter(keyBytes), iv), null));
      return useCipher.process(ciphertext);
    }
    return Uint8List.fromList(currentChunk);
  }
}
