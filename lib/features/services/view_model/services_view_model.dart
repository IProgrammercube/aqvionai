import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';
import 'package:aqvionai/features/services/data/server_services.dart';
import 'package:aqvionai/features/services/model/server_service.dart';

part 'services_view_model.freezed.dart';

@freezed
abstract class ServicesState with _$ServicesState {
  const factory ServicesState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,

    /// Null until they have been read.
    List<ServerService>? services,

    /// Whether the signed-in user may start and stop services.
    @Default(false) bool canControl,

    /// Names of the services that are being started or stopped.
    @Default(<String>{}) Set<String> busy,

    /// Why the last reading failed.
    String? problem,
  }) = _ServicesState;
}

/// Lists and controls the services of one server.
class ServicesViewModel extends Notifier<ServicesState> {
  ServicesViewModel(this.tabId);

  static const refreshInterval = Duration(seconds: 5);

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  ServerServices? _services;
  Timer? _timer;
  Future<void>? _reading;

  /// Null while not connected.
  ServerServices? get serverServices => _services;

  @override
  ServicesState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _connection?.close();
    });
    return const ServicesState();
  }

  Future<void> start(SavedServer server) async {
    _server = server;
    if (server.sshKeyName == null) {
      state = state.copyWith(needsKey: true);
    } else {
      await connect();
    }
  }

  Future<void> pickKeyFile() async {
    final service = ref.read(sshServiceProvider);
    final path = await service.pickKeyFile();
    if (path == null || !ref.mounted) return;
    try {
      _key = await service.readKeyFile(path);
    } on FormatException catch (e) {
      return _connectFailed(e.message);
    }
    if (!ref.mounted) return;
    state = state.copyWith(needsKey: false);
    await connect();
  }

  /// Pass [trustedFingerprint] once the user has accepted a changed identity.
  Future<void> connect({String? trustedFingerprint}) async {
    if (state.status != ConnectionStatus.disconnected) return;
    state = state.copyWith(
      status: ConnectionStatus.connecting,
      notice: null,
      changedFingerprint: null,
    );
    try {
      final connection = await connectToServer(ref, _server,
          key: _key, trustedFingerprint: trustedFingerprint);
      if (!ref.mounted) return connection.close();
      _connected(connection);
    } on SshException catch (e) {
      _connectFailed(e.message);
      if (e is HostIdentityChanged && ref.mounted) {
        state = state.copyWith(changedFingerprint: e.fingerprint);
      }
    }
  }

  void _connected(SshConnection connection) {
    _connection = connection;
    _services = ServerServices(connection);
    _reading = null;
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _services = null;
      _timer?.cancel();
      state = state.copyWith(
        status: ConnectionStatus.disconnected,
        problem: null,
        notice: (text: 'Disconnected from ${state.login}.', isError: false),
      );
    }));
    state = state.copyWith(
      status: ConnectionStatus.connected,
      login: '${_server.username}@${_server.host}',
    );
    unawaited(refresh());
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Reads the list, then plans the next reading.
  Future<void> refresh() =>
      _reading ??= _read().whenComplete(() => _reading = null);

  Future<void> _read() async {
    final services = _services;
    if (services == null) return;
    _timer?.cancel();
    try {
      final list = await services.read();
      if (!ref.mounted || _services != services) return;
      state = state.copyWith(
          services: list, canControl: services.canControl, problem: null);
    } on SshException catch (e) {
      if (!ref.mounted || _services != services) return;
      state = state.copyWith(problem: e.message);
    }
    _timer = Timer(refreshInterval, refresh);
  }

  /// Returns what became of the service, or null if the connection ended.
  /// Throws an [SshException] if the server refuses.
  Future<ServiceStatus?> control(
      ServerService service, ServiceAction action) async {
    final services = _services;
    if (services == null) {
      throw const SshException('Not connected to the server.');
    }
    if (state.busy.contains(service.name)) return null;
    state = state.copyWith(busy: {...state.busy, service.name});
    try {
      final worked = await services.control(service, action);
      if (!ref.mounted) return null;
      // A reading that has already begun may still show the old status.
      await _reading;
      await refresh();
      if (!ref.mounted) return null;
      if (!worked) return ServiceStatus.failed;
      return state.services
          ?.where((s) => s.name == service.name)
          .firstOrNull
          ?.status;
    } finally {
      if (ref.mounted) {
        state = state.copyWith(busy: {...state.busy}..remove(service.name));
      }
    }
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final servicesViewModelProvider = NotifierProvider.autoDispose
    .family<ServicesViewModel, ServicesState, int>(ServicesViewModel.new);
