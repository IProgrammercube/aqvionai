import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/features/auth/data/auth_api.dart';
import 'package:aqvionai/features/auth/model/auth.dart';
import 'package:aqvionai/features/auth/model/registration.dart';

class AuthRepository {
  AuthRepository(this._api, this._session);

  final AuthApi _api;
  final SessionStore _session;

  Stream<void> get onSessionExpired => _session.onExpired;

  Future<bool> restoreSession() => _session.restore();

  Future<void> login(String username, String password) async {
    final response = await guardApiCall(() =>
        _api.login(LoginRequest(username: username, password: password)));
    await _session.save(
        response.accessToken, Duration(seconds: response.expiresInSeconds));
  }

  /// Succeeds for an address that already has an account too, as the backend
  /// doesn't reveal that.
  Future<RegistrationResponse> register(RegistrationRequest request) =>
      guardApiCall(() => _api.register(request));

  Future<void> resendConfirmation(String email) =>
      guardApiCall(() => _api.resendConfirmation(email));

  Future<Account> account() => guardApiCall(_api.account);

  Future<void> logout() => _session.clear();
}

final authRepositoryProvider = Provider<AuthRepository>((ref) => AuthRepository(
    ref.watch(authApiProvider), ref.watch(sessionStoreProvider)));
