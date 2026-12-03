import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:vaultsync_client/core/crypto/key_transfer.dart';
import 'package:vaultsync_client/core/crypto/key_wrap.dart';

void main() {
  final key = Uint8List.fromList(List.generate(32, (i) => i));
  final passwordKey = Uint8List.fromList(List.generate(32, (i) => 255 - i));

  group('KeyWrap', () {
    test('unwraps what it wrapped', () {
      final kek = KeyWrap.passwordKek(passwordKey);
      final wrapped = KeyWrap.wrap(key, kek, KeyWrap.purposePassword);
      expect(KeyWrap.unwrap(wrapped, kek, KeyWrap.purposePassword), key);
    });

    test('the KEK is not the password key itself', () {
      expect(KeyWrap.passwordKek(passwordKey), isNot(passwordKey));
      expect(KeyWrap.passwordKek(passwordKey), hasLength(32));
    });

    test('each wrap uses a fresh nonce', () {
      final kek = KeyWrap.passwordKek(passwordKey);
      expect(KeyWrap.wrap(key, kek, KeyWrap.purposePassword),
          isNot(KeyWrap.wrap(key, kek, KeyWrap.purposePassword)));
    });

    test('fails with another KEK, another purpose, or a changed byte', () {
      final kek = KeyWrap.passwordKek(passwordKey);
      final wrapped = KeyWrap.wrap(key, kek, KeyWrap.purposePassword);
      expect(() => KeyWrap.unwrap(wrapped, KeyWrap.passwordKek(key), KeyWrap.purposePassword),
          throwsFormatException);
      expect(() => KeyWrap.unwrap(wrapped, kek, KeyWrap.purposeRecovery), throwsFormatException);
      final chars = wrapped.split('');
      chars[20] = chars[20] == 'A' ? 'B' : 'A';
      expect(() => KeyWrap.unwrap(chars.join(), kek, KeyWrap.purposePassword), throwsFormatException);
      expect(() => KeyWrap.unwrap('not base64!', kek, KeyWrap.purposePassword), throwsFormatException);
      expect(() => KeyWrap.unwrap('AAAA', kek, KeyWrap.purposePassword), throwsFormatException);
    });
  });

  group('Base32 and RecoveryCode', () {
    test('round trips', () {
      for (var n = 0; n < 25; n++) {
        final bytes = Uint8List.fromList(List.generate(n, (i) => (i * 37 + n) & 0xFF));
        expect(Base32.decode(Base32.encode(bytes), n), bytes);
      }
    });

    test('matches RFC 4648', () {
      expect(Base32.encode('foobar'.codeUnits), 'MZXW6YTBOI');
    });

    test('a recovery code is 32 characters in groups of 4', () {
      final code = RecoveryCode.generate();
      expect(code.display, matches(RegExp(r'^([A-Z2-7]{4}-){7}[A-Z2-7]{4}$')));
    });

    test('parsing forgives case, separators and 0/1/8 typos', () {
      final code = RecoveryCode.generate();
      final typed = code.display.toLowerCase().replaceAll('-', ' ').replaceAll('o', '0').replaceAll('i', '1');
      expect(RecoveryCode.parse(typed)!.value, code.value);
    });

    test('rejects codes of the wrong length or with other characters', () {
      final code = RecoveryCode.generate().display;
      expect(RecoveryCode.parse(code.substring(0, code.length - 1)), isNull);
      expect(RecoveryCode.parse('${code}A'), isNull);
      expect(RecoveryCode.parse(code.replaceRange(0, 1, '9')), isNull);
    });

    test('the recovery KEK opens what it wrapped', () {
      final code = RecoveryCode.generate();
      final wrapped = KeyWrap.wrap(key, KeyWrap.recoveryKek(code.value), KeyWrap.purposeRecovery);
      final parsed = RecoveryCode.parse(code.display)!;
      expect(KeyWrap.unwrap(wrapped, KeyWrap.recoveryKek(parsed.value), KeyWrap.purposeRecovery), key);
    });
  });

  group('KeyTransfer', () {
    test('the new device opens the key the old device sent', () {
      final request = KeyTransferRequest.create();
      final answer = KeyTransfer.answer(
        transferId: 't1',
        requesterPublicKey: request.publicKey,
        codeText: request.displayCode.toLowerCase(),
        masterKey: key,
      );
      expect(request.open(transferId: 't1', responderPublicKey: answer.publicKey, payload: answer.payload), key);
    });

    test('a mistyped code fails on the new device', () {
      final request = KeyTransferRequest.create();
      final other = KeyTransferRequest.create();
      final answer = KeyTransfer.answer(
        transferId: 't1',
        requesterPublicKey: request.publicKey,
        codeText: other.displayCode,
        masterKey: key,
      );
      expect(() => request.open(transferId: 't1', responderPublicKey: answer.publicKey, payload: answer.payload),
          throwsFormatException);
    });

    test('an answer made for another request fails', () {
      final request = KeyTransferRequest.create();
      final answer = KeyTransfer.answer(
          transferId: 't1', requesterPublicKey: request.publicKey, codeText: request.displayCode, masterKey: key);
      expect(() => request.open(transferId: 't2', responderPublicKey: answer.publicKey, payload: answer.payload),
          throwsFormatException);
    });

    test('a server that swaps in its own public key cannot open the answer without the code', () {
      final victim = KeyTransferRequest.create();
      final server = KeyTransferRequest.create(); // the server's own key pair and a guessed code
      final answer = KeyTransfer.answer(
          transferId: 't1', requesterPublicKey: server.publicKey, codeText: victim.displayCode, masterKey: key);
      expect(() => server.open(transferId: 't1', responderPublicKey: answer.publicKey, payload: answer.payload),
          throwsFormatException);
    });

    test('a malformed code or public key is refused before anything is sent', () {
      final request = KeyTransferRequest.create();
      expect(
          () => KeyTransfer.answer(
              transferId: 't', requesterPublicKey: request.publicKey, codeText: 'ABCD', masterKey: key),
          throwsFormatException);
      expect(
          () => KeyTransfer.answer(
              transferId: 't', requesterPublicKey: 'AAAA', codeText: request.displayCode, masterKey: key),
          throwsFormatException);
    });

    test('the display code is 16 characters in groups of 4', () {
      expect(KeyTransferRequest.create().displayCode, matches(RegExp(r'^([A-Z2-7]{4}-){3}[A-Z2-7]{4}$')));
    });
  });
}
