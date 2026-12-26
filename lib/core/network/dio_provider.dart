import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/auth_interceptor.dart';
import 'package:aqvionai/core/storage/session_store.dart';

const _configuredBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Set with `--dart-define=API_BASE_URL=...`; otherwise the backend on this computer.
String get defaultBaseUrl {
  if (_configuredBaseUrl.isNotEmpty) return _configuredBaseUrl;
  // The Android emulator reaches the host computer through this address.
  final isAndroid = !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  return isAndroid ? 'http://10.0.2.2:8080' : 'http://localhost:8080';
}

Dio createDio(SessionStore session, {String? baseUrl}) {
  final dio = Dio(BaseOptions(
    baseUrl: baseUrl ?? defaultBaseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 15),
  ));
  // Do not add a LogInterceptor: it would print passwords and tokens.
  dio.interceptors.add(AuthInterceptor(session));
  return dio;
}

final dioProvider = Provider<Dio>((ref) {
  final dio = createDio(ref.watch(sessionStoreProvider));
  ref.onDispose(dio.close);
  return dio;
});
