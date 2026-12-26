import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/activity/data/activity_reader.dart';
import 'package:aqvionai/features/activity/model/server_activity.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';

part 'activity_view_model.freezed.dart';

/// The values of one moment that the charts show.
typedef ActivityPoint = ({
  DateTime time,
  double cpu,
  double memory,
  Speeds network,
  Speeds disk,
});

@freezed
abstract class ActivityState with _$ActivityState {
  const factory ActivityState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,

    /// The latest reading.
    ServerActivity? activity,

    /// The last [ActivityViewModel.historyLength], oldest first.
    @Default(<ActivityPoint>[]) List<ActivityPoint> history,

    /// Why the last reading failed.
    String? problem,
    @Default(false) bool isPaused,

    /// Time between two readings.
    @Default(Duration(seconds: 2)) Duration interval,
  }) = _ActivityState;
}

/// Follows what one server is doing.
class ActivityViewModel extends Notifier<ActivityState> {
  ActivityViewModel(this.tabId);

  static const historyLength = Duration(minutes: 5);

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  ActivityReader? _reader;
  Timer? _timer;
  bool _isReading = false;

  @override
  ActivityState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _connection?.close();
    });
    return const ActivityState();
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
    _reader = ActivityReader(connection);
    _isReading = false;
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _reader = null;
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
      isPaused: false,
    );
    unawaited(_read());
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Reads once, then plans the next reading.
  Future<void> _read() async {
    final reader = _reader;
    if (reader == null || _isReading) return;
    _timer?.cancel();
    _isReading = true;
    try {
      final activity = await reader.read();
      if (!ref.mounted || _reader != reader) return;
      state = state.copyWith(
        activity: activity,
        history: _extended(activity),
        problem: null,
      );
    } on SshException catch (e) {
      if (!ref.mounted || _reader != reader) return;
      state = state.copyWith(problem: e.message);
    } finally {
      if (ref.mounted && _reader == reader) {
        _isReading = false;
        // The first reading has no rates yet, so the second follows quickly.
        final isFirst = state.problem == null && state.activity?.cpu == null;
        if (!state.isPaused || isFirst) {
          _timer = Timer(
              isFirst ? const Duration(seconds: 1) : state.interval, _read);
        }
      }
    }
  }

  List<ActivityPoint> _extended(ServerActivity activity) {
    final (cpu, network, disk) =
        (activity.cpu, activity.network, activity.diskSpeed);
    if (cpu == null || network == null || disk == null) return state.history;
    final oldest = activity.time.subtract(historyLength);
    return [
      for (final point in state.history)
        if (point.time.isAfter(oldest)) point,
      (
        time: activity.time,
        cpu: cpu,
        memory: percent(activity.memory.used, activity.memory.total),
        network: network,
        disk: disk,
      ),
    ];
  }

  void togglePause() {
    state = state.copyWith(isPaused: !state.isPaused);
    if (state.isPaused) {
      _timer?.cancel();
    } else {
      _reader?.restart();
      unawaited(_read());
    }
  }

  void setInterval(Duration interval) {
    state = state.copyWith(interval: interval);
    if (!state.isPaused) unawaited(_read());
  }

  /// Throws an [SshException] if the server refuses.
  Future<void> stopProcess(ServerProcess process, {bool force = false}) async {
    final reader = _reader;
    if (reader == null) {
      throw const SshException('Not connected to the server.');
    }
    await reader.stop(process, force: force);
    if (ref.mounted) await _read();
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final activityViewModelProvider = NotifierProvider.autoDispose
    .family<ActivityViewModel, ActivityState, int>(ActivityViewModel.new);
