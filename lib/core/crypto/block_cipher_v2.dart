import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:pointycastle/export.dart' hide Digest;

/// Block format 2 (`NEOSYN2`): magic(7) + nonce(12) + AES-256-GCM ciphertext
/// + tag(16), exactly [overhead] bytes larger than the plaintext block.
///
/// - Two keys are derived from the 32-byte master key:
///   `K_enc = HMAC-SHA256(master, "vaultsync/v2/enc")` and
///   `K_nonce = HMAC-SHA256(master, "vaultsync/v2/nonce")`.
/// - The nonce is convergent, so delta sync still works:
///   `HMAC-SHA256(K_nonce, index_be64 || plaintext)[:12]`.
/// - AAD = magic || index_be64, so a block moved to another position fails.
///
/// The server's app/services/block_crypto.py is the reference; the vectors in
/// test/fixtures/block_v2.json pin this implementation to it.
class BlockCipherV2 {
  static const String magic = 'NEOSYN2';
  static const int nonceSize = 12;
  static const int tagSize = 16;
  static const int overhead = 7 + nonceSize + tagSize; // 35
  static final Uint8List magicBytes = Uint8List.fromList(utf8.encode(magic));

  final Uint8List encKey;
  final Uint8List nonceKey;

  BlockCipherV2._(this.encKey, this.nonceKey);

  factory BlockCipherV2(Uint8List masterKey) {
    final key = masterKey.sublist(0, 32);
    return BlockCipherV2._(
      Uint8List.fromList(Hmac(sha256, key).convert(utf8.encode('vaultsync/v2/enc')).bytes),
      Uint8List.fromList(Hmac(sha256, key).convert(utf8.encode('vaultsync/v2/nonce')).bytes),
    );
  }

  static Uint8List _index(int index) {
    final b = ByteData(8);
    b.setUint32(0, (index >> 32) & 0xFFFFFFFF);
    b.setUint32(4, index & 0xFFFFFFFF);
    return b.buffer.asUint8List();
  }

  static bool isV2(List<int> block) {
    if (block.length < 7) return false;
    for (var i = 0; i < 7; i++) {
      if (block[i] != magicBytes[i]) return false;
    }
    return true;
  }

  Uint8List encrypt(List<int> plaintext, int index) {
    final idx = _index(index);
    final macInput = Uint8List(8 + plaintext.length)
      ..setRange(0, 8, idx)
      ..setRange(8, 8 + plaintext.length, plaintext);
    final nonce = Uint8List.fromList(
        Hmac(sha256, nonceKey).convert(macInput).bytes.sublist(0, nonceSize));

    final aad = Uint8List(15)
      ..setRange(0, 7, magicBytes)
      ..setRange(7, 15, idx);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(encKey), tagSize * 8, nonce, aad));
    final sealed = gcm.process(plaintext is Uint8List ? plaintext : Uint8List.fromList(plaintext));

    return Uint8List(overhead - tagSize + sealed.length)
      ..setRange(0, 7, magicBytes)
      ..setRange(7, 7 + nonceSize, nonce)
      ..setRange(7 + nonceSize, 7 + nonceSize + sealed.length, sealed);
  }

  /// Throws if the block was changed, moved to another [index], or encrypted
  /// with another key.
  Uint8List decrypt(List<int> block, int index) {
    if (block.length < overhead || !isV2(block)) {
      throw const FormatException('Not a format 2 (NEOSYN2) block');
    }
    final bytes = block is Uint8List ? block : Uint8List.fromList(block);
    final nonce = Uint8List.sublistView(bytes, 7, 7 + nonceSize);
    final aad = Uint8List(15)
      ..setRange(0, 7, magicBytes)
      ..setRange(7, 15, _index(index));
    final gcm = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(encKey), tagSize * 8, nonce, aad));
    try {
      return gcm.process(Uint8List.sublistView(bytes, 7 + nonceSize));
    } on InvalidCipherTextException {
      throw const FormatException(
        'Block failed authentication: it was changed, moved, or encrypted with '
        'another key.',
      );
    }
  }
}

/// What this client can do, sent on every request: the block formats it
/// reads (so the server knows when format 2 can be switched on, see its
/// crypto_format.py), and `kw`, key wrapping (so the server lets it sign in
/// to an account whose password was reset, see its account_keys.py).
const String cryptoCapabilityHeader = 'x-vaultsync-crypto';
const String cryptoCapability = '1,2,kw';

/// Adds [cryptoCapabilityHeader] to every request.
class CryptoCapabilityClient extends http.BaseClient {
  final http.Client _inner;
  CryptoCapabilityClient(this._inner);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    request.headers[cryptoCapabilityHeader] = cryptoCapability;
    return _inner.send(request);
  }

  @override
  void close() => _inner.close();
}
