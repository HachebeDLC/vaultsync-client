import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:pointycastle/export.dart' hide Digest;

import 'key_wrap.dart';

/// Sends the master key from a device that has it to a new one, through the
/// server, without the server being able to read it.
///
/// 1. The new device makes an ephemeral P-256 key pair and a random 80-bit
///    code, posts the public key to the server and shows the code.
/// 2. The user types the code on a device that has the key. That device makes
///    its own ephemeral pair and encrypts the key with
///    `k = HMAC-SHA256(code, "vaultsync/key-transfer" || ECDH || pubNew || pubOld)`,
///    AES-256-GCM, AAD = the request id, and posts its public key and the
///    result.
/// 3. The new device derives the same k and opens it.
///
/// The code never reaches the server. A server that swapped the new device's
/// public key for its own would get a ciphertext it can only open by guessing
/// the code (80 bits) within the request's 10 minutes. A wrong code typed on
/// the old device makes step 3 fail, and the new device starts again.
class KeyTransfer {
  static const int codeBytes = 10;
  static final ECDomainParameters _domain = ECDomainParameters('secp256r1');

  static SecureRandom _secureRandom() =>
      FortunaRandom()..seed(KeyParameter(randomBytes(32)));

  static AsymmetricKeyPair<PublicKey, PrivateKey> _newPair() {
    final gen = ECKeyGenerator()
      ..init(ParametersWithRandom(ECKeyGeneratorParameters(_domain), _secureRandom()));
    return gen.generateKeyPair();
  }

  static Uint8List _encodePublic(ECPublicKey key) => key.Q!.getEncoded(false);

  static ECPublicKey _decodePublic(String b64) {
    final bytes = base64Url.decode(base64Url.normalize(b64));
    if (bytes.length != 65 || bytes[0] != 4) throw const FormatException('Bad public key');
    final point = _domain.curve.decodePoint(bytes);
    if (point == null || point.isInfinity) throw const FormatException('Bad public key');
    return ECPublicKey(point, _domain);
  }

  static Uint8List _bigIntBytes(BigInt v, int length) {
    final out = Uint8List(length);
    var x = v;
    for (var i = length - 1; i >= 0; i--) {
      out[i] = (x & BigInt.from(0xFF)).toInt();
      x = x >> 8;
    }
    return out;
  }

  static Uint8List _sessionKey(Uint8List code, ECPrivateKey mine, ECPublicKey theirs,
      Uint8List pubNew, Uint8List pubOld) {
    final agreement = ECDHBasicAgreement()..init(mine);
    final z = _bigIntBytes(agreement.calculateAgreement(theirs), 32);
    final input = <int>[...utf8.encode('vaultsync/key-transfer'), ...z, ...pubNew, ...pubOld];
    return Uint8List.fromList(Hmac(sha256, code).convert(input).bytes);
  }

  /// The device that has the key: encrypts [masterKey] for the request.
  /// Throws [FormatException] if [codeText] is not a well-formed code.
  static ({String publicKey, String payload}) answer({
    required String transferId,
    required String requesterPublicKey,
    required String codeText,
    required Uint8List masterKey,
  }) {
    final code = Base32.decode(codeText, codeBytes);
    if (code == null) throw const FormatException('Bad code');
    final theirs = _decodePublic(requesterPublicKey);
    final pair = _newPair();
    final pubOld = _encodePublic(pair.publicKey as ECPublicKey);
    final k = _sessionKey(code, pair.privateKey as ECPrivateKey, theirs,
        _encodePublic(theirs), pubOld);

    final nonce = randomBytes(12);
    final gcm = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(k), 128, nonce,
          Uint8List.fromList(utf8.encode(transferId))));
    final sealed = gcm.process(masterKey);
    return (publicKey: base64Url.encode(pubOld), payload: base64Url.encode([...nonce, ...sealed]));
  }
}

/// The new device's side of a [KeyTransfer].
class KeyTransferRequest {
  final AsymmetricKeyPair<PublicKey, PrivateKey> _pair;
  final Uint8List code;

  KeyTransferRequest._(this._pair, this.code);

  factory KeyTransferRequest.create() =>
      KeyTransferRequest._(KeyTransfer._newPair(), randomBytes(KeyTransfer.codeBytes));

  Uint8List get _pub => KeyTransfer._encodePublic(_pair.publicKey as ECPublicKey);

  String get publicKey => base64Url.encode(_pub);

  /// What the user types on the other device, e.g. `ABCD-EFGH-IJKL-MNOP`.
  String get displayCode => Base32.group(Base32.encode(code));

  /// Opens the other device's answer. Throws [FormatException] if it was made
  /// with another code (mistyped) or for another request.
  Uint8List open({required String transferId, required String responderPublicKey, required String payload}) {
    final theirs = KeyTransfer._decodePublic(responderPublicKey);
    final k = KeyTransfer._sessionKey(code, _pair.privateKey as ECPrivateKey, theirs, _pub,
        KeyTransfer._encodePublic(theirs));
    final bytes = base64Url.decode(base64Url.normalize(payload));
    if (bytes.length < 12 + 16) throw const FormatException('Bad answer');
    final gcm = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(k), 128, Uint8List.sublistView(bytes, 0, 12),
          Uint8List.fromList(utf8.encode(transferId))));
    try {
      return gcm.process(Uint8List.sublistView(bytes, 12));
    } on InvalidCipherTextException {
      throw const FormatException('The code typed on the other device did not match');
    }
  }
}
