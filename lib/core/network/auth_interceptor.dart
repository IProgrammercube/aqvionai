import 'dart:async';

import 'package:dio/dio.dart';

import 'package:aqvionai/core/storage/session_store.dart';

/// Adds the login token to requests, and ends the session when the backend rejects it.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._session);

  static const _tokenKey = 'sessionToken';

  final SessionStore _session;

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) {
    final token = _session.token;
    if (token != null) {
      options.headers['Authorization'] = 'Bearer $token';
      options.extra[_tokenKey] = token;
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final token = err.requestOptions.extra[_tokenKey];
    if (err.response?.statusCode == 401 && token is String) {
      unawaited(_session.expire(token));
    }
    handler.next(err);
  }
}
