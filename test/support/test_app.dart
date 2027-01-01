import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/network/browser.dart';
import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/core/storage/local_files.dart';
import 'package:aqvionai/main.dart';

import 'fake_activity.dart';
import 'fake_build.dart';
import 'fake_docker.dart';
import 'fake_files.dart';
import 'fake_installer.dart';
import 'fake_services.dart';
import 'fake_stack.dart';

/// In-memory stand-in for the backend, below Dio, so the real API code is tested.
class FakeBackend implements HttpClientAdapter {
  /// The key sent with the last created server.
  Map<String, dynamic>? lastKey;
  final List<Map<String, dynamic>> servers = [];

  /// Saved connections by kind, for a second one with any other key. The
  /// secrets are those sent with them.
  final Map<String, Map<String, dynamic>> connections = {};
  final List<String?> connectionSecrets = [];
  final List<Map<String, dynamic>> testedConnections = [];
  Map<String, dynamic> connectionTest = {'ok': true, 'message': 'Connected.'};
  String? connectionProblem;

  /// Whether the user may not see the saved connections.
  bool connectionsHidden = false;

  /// Kinds whose secret was fetched for setting up Jenkins.
  final List<String> releasedSecrets = [];
  final List<String?> authorization = [];
  bool sessionExpired = false;
  bool offline = false;
  Map<String, String>? fieldErrors;

  /// Bodies of registrations and requests for a new link.
  final List<Map<String, dynamic>> registrations = [];
  bool confirmationRequired = true;
  bool planActive = true;

  /// The users of the organisation.
  final List<Map<String, dynamic>> team = [];

  /// Requests for access to servers.
  final List<Map<String, dynamic>> accessRequests = [];

  /// The times up to which decisions were marked as seen.
  final List<String> seenUntil = [];

  bool paymentsEnabled = true;

  /// What the backend answers about any payment.
  String paymentStatus = 'OPEN';

  /// The bodies of started payments.
  final List<Map<String, dynamic>> startedPayments = [];

  /// Details added to the signed-in user's account.
  Map<String, dynamic> account = {};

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
    if (options.path.endsWith('/auth/register') ||
        options.path.endsWith('/auth/resend-confirmation')) {
      if (fieldErrors != null) {
        return _json({'detail': 'Invalid', 'errors': fieldErrors}, 400);
      }
      registrations.add(body as Map<String, dynamic>);
      return _json({'confirmationRequired': confirmationRequired}, 202);
    }
    if (options.path.contains('/payments/')) {
      return _json({
        'status': paymentStatus,
        'coversUntil':
            paymentStatus == 'PAID' ? '2027-02-15T10:00:00Z' : null,
      });
    }
    if (options.path.endsWith('/payments') ||
        options.path.endsWith('/register/payment')) {
      startedPayments.add(body as Map<String, dynamic>);
      return paymentsEnabled
          ? _json({
              'id': 'payment-${startedPayments.length}',
              'url': 'https://rzp.example/${startedPayments.length}',
            })
          : _json({'detail': 'Payments are not set up yet'}, 503);
    }
    authorization.add(options.headers['Authorization'] as String?);
    if (sessionExpired) return ResponseBody.fromString('', 401);
    if (options.path.contains('/connections')) {
      // Like the backend, which gives each a number and a name.
      for (final (i, saved) in connections.values.indexed) {
        saved['id'] ??= i + 1;
        saved['name'] ??= switch (saved['kind']) {
          'GIT' => 'Git',
          'QUAY' => 'Quay',
          _ => 'Saved ${saved['kind']}',
        };
      }
      final [kind, ...rest] = [...options.path.split('/').skip(4), ''];
      final id = int.tryParse(rest.firstOrNull ?? '');
      final key = connections.entries
          .where((e) => e.value['id'] == id && e.value['kind'] == kind)
          .firstOrNull
          ?.key;
      if (id != null && key == null) {
        return _json({'detail': 'This login is no longer saved'}, 404);
      }
      switch (options.method) {
        case 'GET' when kind.isNotEmpty:
          releasedSecrets.add(key!);
          return _json({'secret': 'secret of $key'});
        case 'GET' when connectionsHidden:
          return _json({'detail': 'Not for you'}, 403);
        case 'GET':
          return _json(connections.values.toList());
        case 'DELETE':
          connections.remove(key);
          return ResponseBody.fromString('', 204);
        case 'POST' when rest.firstOrNull == 'test':
          testedConnections.add(body as Map<String, dynamic>);
          return _json(connectionTest);
        default:
          if (connectionProblem case final problem?) {
            return _json({'detail': problem}, 400);
          }
          final sent = body as Map<String, dynamic>;
          connectionSecrets.add(sent['secret'] as String?);
          final newId = connections.values
                  .fold(0, (max, c) => (c['id'] as int) > max ? c['id'] as int : max) +
              1;
          final place =
              key ?? (connections.containsKey(kind) ? '$kind $newId' : kind);
          return _json(connections[place] = {
            'id': id ?? newId,
            'kind': kind,
            'name': sent['name'],
            'details': sent['details'],
            'hasSecret': sent['secret'] != null ||
                connections[key]?['hasSecret'] == true,
          });
      }
    }
    if (options.path.contains('/access-requests')) {
      if (options.method == 'GET') return _json(accessRequests);
      final parts = options.path.split('/');
      if (parts.last == 'seen') {
        seenUntil.add((body as Map<String, dynamic>)['until'] as String);
        for (final request in accessRequests) {
          request['seen'] = true;
        }
        return ResponseBody.fromString('', 204);
      }
      if (parts.last == 'access-requests') {
        final server = servers
            .singleWhere((s) => '${s['id']}' == parts[parts.length - 2]);
        server['access'] = 'PENDING';
        accessRequests.add({
          'id': accessRequests.length + 1,
          'userName': account['name'],
          'userEmail': account['username'],
          'serverId': server['id'],
          'serverName': server['name'],
          ...body as Map<String, dynamic>,
          'status': 'PENDING',
          'requestedAt': '2026-12-30T10:00:00Z',
        });
        return ResponseBody.fromString('', 201);
      }
      accessRequests.singleWhere(
              (r) => '${r['id']}' == parts[parts.length - 2])['status'] =
          parts.last == 'approve' ? 'APPROVED' : 'DECLINED';
      return ResponseBody.fromString('', 204);
    }
    if (options.path.contains('/team')) {
      switch (options.method) {
        case 'POST':
          final added = body as Map<String, dynamic>;
          if (team.any((user) => user['username'] == added['email'])) {
            return _json(
                {'detail': 'This email address already has an account'}, 409);
          }
          team.add({
            'id': team.length + 1,
            'username': added['email'],
            'name': added['name'],
            'role': added['role'],
            'createdAt': '2026-12-30T10:00:00Z',
            'removable': true,
          });
          return _json(team.last, 201);
        case 'DELETE':
          team.removeWhere((u) => options.path.endsWith('/${u['id']}'));
          return ResponseBody.fromString('', 204);
        default:
          return _json(team);
      }
    }
    if (options.method == 'POST') {
      if (fieldErrors != null) {
        return _json({'detail': 'Invalid', 'errors': fieldErrors}, 400);
      }
      // Like the real backend, returns the key's name but never the key.
      final server = {...body as Map<String, dynamic>};
      final key = server.remove('sshKey') as Map<String, dynamic>?;
      lastKey = key;
      servers.add({
        ...server,
        'id': servers.length + 1,
        'sshKeyName': key?['name'],
      });
      return _json(servers.last, 201);
    }
    if (options.path.endsWith('/billing')) {
      return _json({
        'paymentsEnabled': paymentsEnabled,
        'offers': account['plan'] == 'TRIAL'
            ? [
                {'tier': 'SOLO', 'amount': 100, 'maxServers': 5},
              ]
            : [
                {'tier': 'ALPHA', 'amount': 200, 'maxServers': 5},
                {'tier': 'BETA', 'amount': 300, 'maxServers': 25},
                {'tier': 'GAMMA', 'amount': 550, 'maxServers': null},
              ],
        'payments': [
          if (paymentStatus == 'PAID')
            {
              'id': 'payment-1',
              'tier': 'BETA',
              'amount': 300,
              'paidAt': '2027-01-16T10:00:00Z',
              'coversUntil': '2027-02-15T10:00:00Z',
            },
        ],
      });
    }
    if (options.path.endsWith('/account')) {
      return _json({'username': 'admin', 'active': planActive, ...account});
    }
    if (options.path.endsWith('/ssh-key')) {
      return _json({'name': 'aws.pem', 'privateKey': 'stored key'});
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

class FakeSsh implements SshService {
  FakeSsh({FakeActivity? activity}) : activity = activity ?? FakeActivity();

  /// Everything typed, by all connections.
  String typed = '';
  final List<FakeConnection> connections = [];
  final files = FakeFiles();
  final FakeActivity activity;
  final services = FakeServices();
  final installer = FakeInstaller();
  final docker = FakeDocker();
  final build = FakeBuild();
  final stack = FakeStack();

  /// How packing a folder ends. Null if the connection is lost.
  int? packExitCode = 0;
  bool rejectKey = false;
  String? unreadableKey;
  bool closed = false;
  SshKeyFile? usedKey;
  int? usedPort;

  /// When set, only a connection trusting this new identity is accepted.
  String? changedFingerprint;

  /// Hosts with an open connection.
  final List<String> openHosts = [];

  @override
  Future<String?> pickKeyFile() async => '/keys/test.pem';

  @override
  Future<SshKeyFile> readKeyFile(String path) async {
    if (unreadableKey case final message?) throw FormatException(message);
    return SshKeyFile(name: path.split('/').last, privateKey: 'test key');
  }

  @override
  Future<SshConnection> connect(
      {required String host,
      int port = 22,
      required String username,
      required SshKeyFile key,
      String? trustedFingerprint}) async {
    if (rejectKey) throw const SshException('key rejected');
    if (changedFingerprint case final changed?
        when changed != trustedFingerprint) {
      throw HostIdentityChanged(changed);
    }
    usedKey = key;
    usedPort = port;
    openHosts.add(host);
    final connection = FakeConnection(this, host);
    connections.add(connection);
    return connection;
  }
}

/// Answers `hostname` with the host, and echoes nothing else.
class FakeConnection implements SshConnection, SshShell {
  FakeConnection(this._ssh, this._host);

  final FakeSsh _ssh;
  final String _host;
  final _done = Completer<void>();
  final _output = StreamController<String>();
  String _line = '';
  (int, int)? size;

  @override
  String get fingerprint => 'SHA256:test';

  @override
  bool get firstSeen => true;

  @override
  Future<void> get done => _done.future;

  @override
  Stream<String> get output => _output.stream;

  @override
  Future<SshShell> openShell({required int columns, required int rows}) async {
    size = (columns, rows);
    return this;
  }

  void show(String text) => _output.add(text);

  @override
  Future<RemoteFiles> openFiles() async => _ssh.files;

  @override
  Future<SshResult> run(String command,
          {String input = '',
          Duration timeout = const Duration(minutes: 2)}) async =>
      _ssh.stack.run(command, input) ??
      _ssh.build.run(command, input) ??
      _ssh.docker.run(command, input) ??
      _ssh.installer.run(command, input) ??
      _ssh.services.run(command) ??
      _ssh.activity.run(command) ??
      _ssh.files.run(command, input);

  @override
  Future<SshProcess> start(String command) async {
    if (_ssh.stack.start(command) ?? _ssh.build.start(command) ?? _ssh.docker.start(command) ??
            _ssh.installer.start(command) ?? _ssh.services.start(command)
        case final log?) {
      return log;
    }
    _ssh.files.commands.add(command);
    return FakeProcess(_ssh.packExitCode);
  }

  @override
  void write(String input) {
    _ssh.typed += input;
    _line += input;
    if (!_line.contains(RegExp(r'[\r\n]'))) return;
    if (_line.trim() == 'hostname') show('I am $_host\r\n');
    _line = '';
  }

  @override
  void resize(int columns, int rows) => size = (columns, rows);

  @override
  void close() {
    if (_done.isCompleted) return;
    _done.complete();
    _ssh.closed = true;
    _ssh.openHosts.remove(_host);
  }
}

late FakeBackend backend;
late FakeSsh ssh;
late FakeLocalFiles local;

/// Pages opened in the browser, and whether opening works.
late List<String> openedPages;
late bool browserWorks;

/// Call from setUp: gives each test empty fakes and storage.
void resetFakes() {
  backend = FakeBackend();
  ssh = FakeSsh();
  local = FakeLocalFiles();
  openedPages = [];
  browserWorks = true;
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
      localFilesProvider.overrideWithValue(local),
      openInBrowserProvider.overrideWithValue((url) async {
        openedPages.add(url);
        return browserWorks;
      }),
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
  await tester.enterText(
      find.widgetWithText(TextField, 'Enter username or email'), 'admin');
  await tester.enterText(
      find.widgetWithText(TextField, 'Enter password'), password);
  final button = find.widgetWithText(TextButton, 'Login');
  await tester.ensureVisible(button);
  await tapAndSettle(tester, button);
}

Map<String, dynamic> savedServer() => {
      'id': 1, 'name': 'Café', 'host': '192.0.2.1', 'port': 22,
      'username': 'ubuntu', 'group': null, 'description': null, 'tags': [],
    };

const storage = FlutterSecureStorage();
