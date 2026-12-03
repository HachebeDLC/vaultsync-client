import 'dart:async';
import 'dart:developer' as developer;
import 'dart:typed_data';

import '../../../core/crypto/key_transfer.dart';
import '../../../core/crypto/key_wrap.dart';
import '../../../core/services/api_client.dart';

/// Handles user authentication, registration, and master key management.
class AuthRepository {
  final ApiClient _apiClient;

  AuthRepository(this._apiClient);

  /// Authenticates a user with email and password, and derives the local master key.
  Future<User?> login(String email, String password) async {
    try {
      final response = await _apiClient.post('/login', body: {
        'email': email,
        'password': password,
      });

      final token = response['token'];
      final refreshToken = response['refresh_token'];
      if (token != null) {
        await _apiClient.setToken(token);
        if (refreshToken != null) await _apiClient.setRefreshToken(refreshToken);
        
        final userData = response['user'];
        await _apiClient.setUserMetadata(userData);
        
        final salt = userData['salt'] ?? email; // Fallback to email for legacy users
        final passwordKey = await _apiClient.derivePasswordKey(password, salt);
        final keyMissing = !await _establishKey(userData, passwordKey);

        return User(id: userData['id'].toString(), email: userData['email'], keyMissing: keyMissing);
      }
      return null;
    } catch (e) {
      developer.log('Login error', name: 'VaultSync', level: 1000, error: e);
      rethrow;
    }
  }

  /// Registers a new user and establishes their initial encryption salt.
  Future<User?> register(String email, String password, String username) async {
    try {
      final response = await _apiClient.post('/register', body: {
        'email': email,
        'password': password,
        'username': username,
      });
      
      final token = response['token'];
      final refreshToken = response['refresh_token'];
      if (token != null) {
        await _apiClient.setToken(token);
        if (refreshToken != null) await _apiClient.setRefreshToken(refreshToken);
        
        final userData = response['user'];
        await _apiClient.setUserMetadata(userData);
        
        final salt = userData['salt'] ?? email; // Fallback to email for legacy users
        final passwordKey = await _apiClient.derivePasswordKey(password, salt);
        final keyMissing = !await _establishKey(userData, passwordKey);

        return User(id: userData['id'].toString(), email: userData['email'], keyMissing: keyMissing);
      }
      return null;
    } catch (e) {
      developer.log('Register error', name: 'VaultSync', level: 1000, error: e);
      rethrow;
    }
  }

  /// Registers a callback that is invoked when the server invalidates the session
  /// (e.g. refresh token rejected with 401). Allows the auth layer to react
  /// without ApiClient needing to know about Riverpod or navigation.
  void setForceLogoutCallback(Function() callback) {
    _apiClient.setForceLogoutCallback(callback);
  }

  /// Signs out: wipes the local session at once, then revokes it on the
  /// server in the background, so signing out never waits on the network.
  Future<void> logout() async {
    final accessToken = await _apiClient.getToken();
    final refreshToken = await _apiClient.getRefreshToken();
    await _apiClient.clearToken();
    unawaited(_apiClient.revokeSession(accessToken, refreshToken));
  }

  /// Wipes local auth data without attempting to notify the server.
  Future<void> clearLocalAuth() async {
    await _apiClient.clearToken();
  }
  
  /// Validates the current session token against the server.
  Future<User?> checkAuth() async {
    try {
      final token = await _apiClient.getToken();
      if (token == null) return null;
      
      // Try to get cached metadata first for instant resume
      final cached = await _apiClient.getUserMetadata();
      if (cached != null) {
        // Run network check in background to verify but return cached for speed
        _apiClient.get('/auth/me').then((response) {
          _apiClient.setUserMetadata(response);
        }).catchError((e) {
          developer.log('Background CheckAuth failed', name: 'VaultSync', level: 900, error: e);
        });
        
        return User(id: cached['id'].toString(), email: cached['email'], keyMissing: !await hasMasterKey());
      }

      final response = await _apiClient.get('/auth/me');
      await _apiClient.setUserMetadata(response);
      return User(id: response['id'].toString(), email: response['email'], keyMissing: !await hasMasterKey());
    } catch (e) {
      developer.log('CheckAuth error', name: 'VaultSync', level: 900, error: e);
      return null;
    }
  }

  // --- Master key ------------------------------------------------------
  //
  // See key_wrap.dart and the server's services/account_keys.py.

  static const _keyPath = '/api/v1/auth/key';
  static const _transferPath = '/api/v1/auth/key-transfer';

  /// Puts the master key in place after login or register. False if the key
  /// is missing (the password was reset): it must come from another device,
  /// the recovery code, or a vault reset.
  Future<bool> _establishKey(Map<String, dynamic> userData, Uint8List passwordKey) async {
    final status = userData['key_status'] as String? ?? 'derived'; // older servers
    final wrapped = userData['wrapped_key'] as String?;

    if (status == 'wrapped' && wrapped != null) {
      try {
        final key = KeyWrap.unwrap(wrapped, KeyWrap.passwordKek(passwordKey), KeyWrap.purposePassword);
        await _apiClient.saveMasterKey(key);
        return true;
      } on FormatException catch (e) {
        // Login worked, so the password is right: the stored copy is bad.
        developer.log('AUTH: wrapped key does not open with this password', name: 'VaultSync', level: 1000, error: e);
        await _apiClient.savePendingPasswordKey(passwordKey);
        return false;
      }
    }
    if (status == 'missing') {
      await _apiClient.savePendingPasswordKey(passwordKey);
      return false;
    }

    // Derived: the password's key is the master key. Store a wrapped copy so
    // a reset password can still reach it later.
    await _apiClient.saveMasterKey(passwordKey);
    await _uploadWrappedKey(passwordKey, passwordKey);
    return true;
  }

  Future<void> _uploadWrappedKey(Uint8List masterKey, Uint8List passwordKey) async {
    try {
      await _apiClient.put(_keyPath, body: {
        'wrapped_key': KeyWrap.wrap(masterKey, KeyWrap.passwordKek(passwordKey), KeyWrap.purposePassword),
      });
    } catch (e) {
      // Older servers have no such route; the key is still derived there.
      developer.log('AUTH: could not store the wrapped key', name: 'VaultSync', level: 900, error: e);
    }
  }

  /// The master key arrived (other device or recovery code): keep it, and
  /// wrap it with the new password so the next login finds it.
  Future<void> _completeWithKey(Uint8List masterKey) async {
    final passwordKey = await _apiClient.getPendingPasswordKey();
    if (passwordKey != null) {
      await _apiClient.put(_keyPath, body: {
        'wrapped_key': KeyWrap.wrap(masterKey, KeyWrap.passwordKek(passwordKey), KeyWrap.purposePassword),
      });
    }
    await _apiClient.saveMasterKey(masterKey);
  }

  Future<bool> hasMasterKey() async => await _apiClient.getEncryptionKey() != null;

  /// `{key_status, has_recovery_code, recovery_wrapped_key, …}` from the server.
  Future<Map<String, dynamic>> keyInfo() => _apiClient.get(_keyPath);

  // --- Password reset by e-mail ---

  Future<void> requestPasswordReset(String email) =>
      _apiClient.post('/api/v1/auth/password/forgot', body: {'email': email.trim()});

  Future<void> resetPassword(String email, String code, String newPassword) =>
      _apiClient.post('/api/v1/auth/password/reset',
          body: {'email': email.trim(), 'code': code.trim(), 'new_password': newPassword});

  // --- Recovery code ---

  /// Stores [code]'s wrapped copy of the master key, replacing any earlier one.
  Future<void> setRecoveryCode(RecoveryCode code) async {
    final key = await _apiClient.getMasterKeyBytes();
    if (key == null) throw StateError('No master key on this device');
    await _apiClient.put(_keyPath, body: {
      'recovery_wrapped_key': KeyWrap.wrap(key, KeyWrap.recoveryKek(code.value), KeyWrap.purposeRecovery),
    });
  }

  Future<void> removeRecoveryCode() => _apiClient.put(_keyPath, body: {'recovery_wrapped_key': ''});

  /// Throws [FormatException] if the code is malformed or not this account's.
  Future<void> useRecoveryCode(String text) async {
    final code = RecoveryCode.parse(text);
    if (code == null) throw const FormatException('Malformed recovery code');
    final wrapped = (await keyInfo())['recovery_wrapped_key'] as String?;
    if (wrapped == null) throw const FormatException('This account has no recovery code');
    final key = KeyWrap.unwrap(wrapped, KeyWrap.recoveryKek(code.value), KeyWrap.purposeRecovery);
    await _completeWithKey(key);
  }

  /// Last resort: deletes every file of the account; the new password's key
  /// becomes the master key.
  Future<void> resetVault() async {
    await _apiClient.post('$_keyPath/reset-vault');
    final passwordKey = await _apiClient.getPendingPasswordKey();
    if (passwordKey == null) throw StateError('Sign in again to start over');
    await _apiClient.saveMasterKey(passwordKey);
    await _uploadWrappedKey(passwordKey, passwordKey);
  }

  // --- Key transfer ---

  /// New device: posts a request; show [KeyTransferRequest.displayCode].
  Future<({KeyTransferRequest request, String id})> startKeyTransfer(String deviceName) async {
    final request = KeyTransferRequest.create();
    final res = await _apiClient.post(_transferPath, body: {
      'public_key': request.publicKey,
      'device_name': deviceName,
    });
    return (request: request, id: res['id'] as String);
  }

  /// New device: true once the key arrived and is stored. Throws
  /// [FormatException] if the other device typed a wrong code (start again),
  /// [ApiException] 404 if the request expired.
  Future<bool> pollKeyTransfer(KeyTransferRequest request, String id) async {
    final res = await _apiClient.get('$_transferPath/$id');
    if (res['answered'] != true) return false;
    try {
      final key = request.open(
        transferId: id,
        responderPublicKey: res['responder_public_key'] as String,
        payload: res['payload'] as String,
      );
      await _completeWithKey(key);
    } finally {
      unawaited(cancelKeyTransfer(id));
    }
    return true;
  }

  Future<void> cancelKeyTransfer(String id) async {
    try {
      await _apiClient.delete('$_transferPath/$id');
    } catch (_) {}
  }

  /// Device with the key: the request waiting for it, or null.
  Future<Map<String, dynamic>?> pendingKeyTransfer() async {
    try {
      return await _apiClient.get(_transferPath);
    } on ApiException catch (e) {
      if (e.statusCode == 404) return null;
      rethrow;
    }
  }

  /// Device with the key: sends it to the request. Throws [FormatException]
  /// for a malformed code; a well-formed but wrong one fails on the other side.
  Future<void> answerKeyTransfer(Map<String, dynamic> transfer, String code) async {
    final key = await _apiClient.getMasterKeyBytes();
    if (key == null) throw StateError('No master key on this device');
    final id = transfer['id'] as String;
    final answer = KeyTransfer.answer(
      transferId: id,
      requesterPublicKey: transfer['public_key'] as String,
      codeText: code,
      masterKey: key,
    );
    await _apiClient.post('$_transferPath/$id/answer',
        body: {'public_key': answer.publicKey, 'payload': answer.payload});
  }
}

/// Represents an authenticated user account.
class User {
  final String id;
  final String email;

  /// Signed in, but this device has no master key yet (the password was
  /// reset): nothing can sync until it gets one.
  final bool keyMissing;

  User({required this.id, required this.email, this.keyMissing = false});

  User withKey() => User(id: id, email: email);
}