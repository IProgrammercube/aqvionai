import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/main.dart';

/// In-memory stand-in for the backend, below Dio, so the real API code is tested.
class FakeBackend implements HttpClientAdapter {
  final List<Map<String, dynamic>> servers = [];
  final List<String?> authorization = [];
  bool sessionExpired = false;
  bool offline = false;
  Map<String, String>? fieldErrors;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    if (offline) {
      throw DioException.connectionError(
          requestOptions: options, reason: 'refused');
    }
    final bytes = <int>[
      if (requestStream != null)
        await for (final chunk in requestStream) ...chunk,
    ];
    final body = bytes.isEmpty ? null : jsonDecode(utf8.decode(bytes));
    if (options.path.endsWith('/auth/login')) {
      return body['password'] == 'right'
          ? _json({
              'accessToken': 'token-1',
              'tokenType': 'Bearer',
              'expiresInSeconds': 3600,
            })
          : _json({'detail': 'Wrong username or password'}, 401);
    }
    authorization.add(options.headers['Authorization'] as String?);
    if (sessionExpired) return ResponseBody.fromString('', 401);
    if (options.method == 'POST') {
      if (fieldErrors != null) {
        return _json({'detail': 'Invalid', 'errors': fieldErrors}, 400);
      }
      servers.add({...body as Map<String, dynamic>, 'id': servers.length + 1});
      return _json(servers.last, 201);
    }
    if (options.method == 'DELETE') {
      servers.removeWhere((s) => options.path.endsWith('/${s['id']}'));
      return ResponseBody.fromString('', 204);
    }
    return _json(servers);
  }

  ResponseBody _json(Object body, [int status = 200]) =>
      ResponseBody.fromBytes(utf8.encode(jsonEncode(body)), status, headers: {
        Headers.contentTypeHeader: ['application/json'],
      });

  @override
  void close({bool force = false}) {}
}

class FakeSsh implements SshService, SshConnection {
  final List<String> commands = [];
  bool rejectKey = false;
  bool closed = false;

  @override
  Future<String?> pickKeyFile() async => '/keys/test.pem';

  @override
  Future<SshConnection> connect(
      {required String host,
      int port = 22,
      required String username,
      required String keyPath}) async {
    if (rejectKey) throw StateError('key rejected');
    return this;
  }

  @override
  Future<void> run(String command,
      {required void Function(String) onOutput,
      required void Function(String) onError}) async {
    commands.add(command);
    if (command.endsWith('&& pwd')) {
      onOutput("/srv/it's here");
    } else {
      onOutput('some output');
      onError('some warning');
    }
  }

  @override
  void close() => closed = true;
}

late FakeBackend backend;
late FakeSsh ssh;

/// Call from setUp: gives each test empty fakes and storage.
void resetFakes() {
  backend = FakeBackend();
  ssh = FakeSsh();
  FlutterSecureStorage.setMockInitialValues({});
}

Finder field(String label) => find.widgetWithText(TextFormField, label);

Future<void> show(WidgetTester tester, Widget screen) async {
  await tester.pumpWidget(ProviderScope(
    retry: (_, _) => null,
    overrides: [
      dioProvider.overrideWith((ref) {
        final dio = createDio(ref.watch(sessionStoreProvider),
            baseUrl: 'http://backend.test');
        dio.httpClientAdapter = backend;
        return dio;
      }),
      sshServiceProvider.overrideWithValue(ssh),
    ],
    child: DevOpsManager(home: screen),
  ));
  await tester.pump();
}

Future<void> showSettled(WidgetTester tester, Widget screen) async {
  await show(tester, screen);
  await tester.pumpAndSettle();
}

void useScreenSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> tapAndSettle(WidgetTester tester, Finder finder) async {
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> login(WidgetTester tester, String password) async {
  await tester.enterText(find.widgetWithText(TextField, 'Username'), 'admin');
  await tester.enterText(
      find.widgetWithText(TextField, 'Password'), password);
  await tapAndSettle(tester, find.text('LOGIN'));
}

Map<String, dynamic> savedServer() => {
      'id': 1, 'name': 'Café', 'host': '192.0.2.1', 'port': 22,
      'username': 'ubuntu', 'group': null, 'description': null, 'tags': [],
    };

const storage = FlutterSecureStorage();
