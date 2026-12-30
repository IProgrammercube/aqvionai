import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Keeps the login token in the platform's secure storage.
///
/// If secure storage is unavailable, the token still works until the app closes.
class SessionStore {
  SessionStore(this._storage, {this.persistent = true});

  static const _tokenKey = 'access_token';
  static const _expiresAtKey = 'access_token_expires_at';

  final FlutterSecureStorage _storage;

  /// Whether a login survives closing the app.
  final bool persistent;

  final _expired = StreamController<void>.broadcast();

  String? _token;
  DateTime? _expiresAt;

  String? get token => _token;

  /// Whether the login's time is over, by this device's clock.
  bool get hasRunOut => _expiresAt?.isBefore(DateTime.now()) ?? false;

  /// Fires when the backend rejects the current token.
  Stream<void> get onExpired => _expired.stream;

  /// Loads a saved token. Returns whether there is one that is still valid.
  Future<bool> restore() async {
    if (!persistent) return false;
    try {
      final token = await _storage.read(key: _tokenKey);
      final expiresAt =
          DateTime.tryParse(await _storage.read(key: _expiresAtKey) ?? '');
      if (token != null &&
          expiresAt != null &&
          expiresAt.isAfter(DateTime.now())) {
        _token = token;
        _expiresAt = expiresAt;
        return true;
      }
    } catch (e) {
      _reportStorageFailure(e);
      return false;
    }
    await clear();
    return false;
  }

  Future<void> save(String token, Duration lifetime) async {
    _token = token;
    final end = _expiresAt = DateTime.now().add(lifetime);
    if (!persistent) return;
    final expiresAt = end.toUtc().toIso8601String();
    try {
      await _storage.write(key: _tokenKey, value: token);
      await _storage.write(key: _expiresAtKey, value: expiresAt);
    } catch (e) {
      _reportStorageFailure(e);
    }
  }

  Future<void> clear() async {
    _token = null;
    _expiresAt = null;
    if (!persistent) return;
    for (final key in [_tokenKey, _expiresAtKey]) {
      try {
        // The macOS keychain reports an error when deleting a missing item.
        if (await _storage.read(key: key) != null) {
          await _storage.delete(key: key);
        }
      } catch (e) {
        _reportStorageFailure(e);
      }
    }
  }

  /// Ends the session if [rejectedToken] is still the one in use.
  Future<void> expire(String rejectedToken) async {
    if (rejectedToken != _token) return;
    await clear();
    _expired.add(null);
  }

  void dispose() => _expired.close();

  static void _reportStorageFailure(Object error) =>
      debugPrint('Secure storage is unavailable: ${error.runtimeType}');
}

final sessionStoreProvider = Provider<SessionStore>((ref) {
  final store = SessionStore(
    const FlutterSecureStorage(
      // The data protection keychain needs an Apple signing team; the login keychain does not.
      mOptions: MacOsOptions(usesDataProtectionKeychain: false),
    ),
    // Without a signing team, macOS sees every rebuild as a different app and
    // asks for the keychain password again, so development builds don't use it.
    persistent:
        !(kDebugMode && defaultTargetPlatform == TargetPlatform.macOS),
  );
  ref.onDispose(store.dispose);
  return store;
});
