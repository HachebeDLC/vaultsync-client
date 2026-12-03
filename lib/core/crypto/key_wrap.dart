import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' hide Digest;

/// Wrapping the master key: how the server keeps a copy it cannot read.
///
/// The master key K encrypts every save. The server stores K only wrapped
/// (AES-256-GCM) with a key-encryption key (KEK) that it never sees:
/// - from the password: `KEK = HMAC-SHA256(PBKDF2(password, salt), "vaultsync/kek/password")`;
/// - from the recovery code: `KEK = HMAC-SHA256(code, "vaultsync/kek/recovery")`.
///
/// Accounts made before wrapping use `K = PBKDF2(password, salt)` itself; it
/// is wrapped the same way, so a new password can wrap the same K later.
///
/// Wrapped form: base64url(0x01 || nonce(12) || ciphertext || tag(16)), with
/// AAD `vaultsync/wrap/<purpose>` so a copy made for one purpose can't be
/// passed off as the other. See the server's services/account_keys.py.
class KeyWrap {
  static const int _version = 1;
  static const int _nonceSize = 12;
  static const String purposePassword = 'password';
  static const String purposeRecovery = 'recovery';

  static Uint8List _hmac(List<int> key, String label) =>
      Uint8List.fromList(Hmac(sha256, key).convert(utf8.encode(label)).bytes);

  static Uint8List passwordKek(Uint8List passwordKey) => _hmac(passwordKey, 'vaultsync/kek/password');

  static Uint8List recoveryKek(Uint8List recoveryCode) => _hmac(recoveryCode, 'vaultsync/kek/recovery');

  static Uint8List _aad(String purpose) => Uint8List.fromList(utf8.encode('vaultsync/wrap/$purpose'));

  static String wrap(Uint8List key, Uint8List kek, String purpose) {
    final nonce = randomBytes(_nonceSize);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(kek), 128, nonce, _aad(purpose)));
    final sealed = gcm.process(key);
    return base64Url.encode([_version, ...nonce, ...sealed]);
  }

  /// Throws [FormatException] if [wrapped] was not made with [kek] for [purpose].
  static Uint8List unwrap(String wrapped, Uint8List kek, String purpose) {
    final Uint8List bytes;
    try {
      bytes = base64Url.decode(base64Url.normalize(wrapped));
    } on FormatException {
      throw const FormatException('Not a wrapped key');
    }
    if (bytes.length < 1 + _nonceSize + 16 || bytes[0] != _version) {
      throw const FormatException('Not a wrapped key');
    }
    final nonce = Uint8List.sublistView(bytes, 1, 1 + _nonceSize);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(kek), 128, nonce, _aad(purpose)));
    try {
      return gcm.process(Uint8List.sublistView(bytes, 1 + _nonceSize));
    } on InvalidCipherTextException {
      throw const FormatException('Wrong key for this wrapped key');
    }
  }
}

final Random _random = Random.secure();

Uint8List randomBytes(int n) => Uint8List.fromList(List.generate(n, (_) => _random.nextInt(256)));

/// RFC 4648 base32 without padding: codes people read and type.
class Base32 {
  static const String alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

  static String encode(List<int> bytes) {
    final out = StringBuffer();
    var buffer = 0, bits = 0;
    for (final b in bytes) {
      buffer = (buffer << 8) | b;
      bits += 8;
      while (bits >= 5) {
        out.write(alphabet[(buffer >> (bits - 5)) & 31]);
        bits -= 5;
      }
    }
    if (bits > 0) out.write(alphabet[(buffer << (5 - bits)) & 31]);
    return out.toString();
  }

  /// Ignores spaces and dashes and case, and reads 0/1/8 as O/I/B, the
  /// letters people mistake them for. Null if anything else is wrong.
  static Uint8List? decode(String text, int expectedBytes) {
    final clean = text
        .toUpperCase()
        .replaceAll(RegExp(r'[\s\-]'), '')
        .replaceAll('0', 'O')
        .replaceAll('1', 'I')
        .replaceAll('8', 'B');
    if (clean.length != (expectedBytes * 8 + 4) ~/ 5) return null;
    final out = <int>[];
    var buffer = 0, bits = 0;
    for (final ch in clean.split('')) {
      final v = alphabet.indexOf(ch);
      if (v < 0) return null;
      buffer = ((buffer << 5) | v) & 0xFFFF;
      bits += 5;
      if (bits >= 8) {
        out.add((buffer >> (bits - 8)) & 0xFF);
        bits -= 8;
      }
    }
    return out.length == expectedBytes ? Uint8List.fromList(out) : null;
  }

  /// `ABCD-EFGH-…` for display.
  static String group(String code, [int size = 4]) {
    final parts = <String>[];
    for (var i = 0; i < code.length; i += size) {
      parts.add(code.substring(i, min(i + size, code.length)));
    }
    return parts.join('-');
  }
}

/// The optional recovery code: 160 random bits, shown once as 32 characters.
class RecoveryCode {
  static const int bytes = 20;

  final Uint8List value;
  RecoveryCode(this.value);

  factory RecoveryCode.generate() => RecoveryCode(randomBytes(bytes));

  static RecoveryCode? parse(String text) {
    final v = Base32.decode(text, bytes);
    return v == null ? null : RecoveryCode(v);
  }

  String get display => Base32.group(Base32.encode(value));
}
