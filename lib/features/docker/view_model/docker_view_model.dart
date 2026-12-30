import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/data/server_docker.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';

part 'docker_view_model.freezed.dart';

/// The deployment that runs, or the last one.
@freezed
abstract class DeployJob with _$DeployJob {
  const factory DeployJob({
    required DeployPlan plan,

    /// Index of the step that runs, or that failed.
    @Default(-1) int step,
    @Default(<String>[]) List<String> lines,
    @Default(JobOutcome.running) JobOutcome outcome,

    /// Why it failed.
    String? message,

    /// Where the container can be reached.
    ({String title, String text})? result,
  }) = _DeployJob;
}

@freezed
abstract class DockerState with _$DockerState {
  const factory DockerState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,

    /// Null until it has been read.
    DockerReading? reading,

    /// Bytes that Docker needs on the disk. Null if not known.
    int? diskUse,
    @Default(false) bool canDeploy,

    /// Names of containers that are being changed.
    @Default(<String>{}) Set<String> busy,

    /// Why the last reading failed.
    String? problem,
    DeployJob? job,
  }) = _DockerState;

  const DockerState._();

  bool get isDeploying => job?.outcome == JobOutcome.running;
}

/// Shows, controls and deploys the containers of one server.
class DockerViewModel extends Notifier<DockerState> {
  DockerViewModel(this.tabId);

  static const refreshInterval = Duration(seconds: 8);
  static const _maxLines = 1000;

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  ServerDocker? _docker;
  Timer? _timer;
  Future<void>? _reading;

  /// The connection on which a deployment is being followed.
  ServerDocker? _followed;

  /// Null while not connected.
  ServerDocker? get serverDocker => _docker;

  @override
  DockerState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _connection?.close();
    });
    return const DockerState();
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
    _docker = ServerDocker(connection);
    _reading = null;
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _docker = null;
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
    unawaited(refresh().then((_) => _readDiskUse()));
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Reads everything, then plans the next reading.
  Future<void> refresh() =>
      _reading ??= _read().whenComplete(() => _reading = null);

  Future<void> _read() async {
    final docker = _docker;
    if (docker == null) return;
    _timer?.cancel();
    try {
      final reading = await docker.read();
      if (!ref.mounted || _docker != docker) return;
      state = state.copyWith(
          reading: reading, canDeploy: docker.canDeploy, problem: null);
      // One that was started before the connection was lost, or whose end was
      // missed meanwhile.
      if (_followed != docker) {
        final plan =
            reading.deploying ?? (state.isDeploying ? state.job!.plan : null);
        if (plan != null) unawaited(_follow(docker, plan));
      }
    } on SshException catch (e) {
      if (!ref.mounted || _docker != docker) return;
      state = state.copyWith(problem: e.message);
    }
    _timer = Timer(refreshInterval, refresh);
  }

  Future<void> _readDiskUse() async {
    final docker = _docker;
    if (docker == null || state.reading?.issue != null) return;
    try {
      final size = await docker.readDiskUse();
      if (ref.mounted && _docker == docker) {
        state = state.copyWith(diskUse: size);
      }
    } on SshException {
      // Only a figure; the rest of the page does not need it.
    }
  }

  ServerDocker get _connectedDocker =>
      _docker ?? (throw const SshException('Not connected to the server.'));

  /// Returns what became of the container, or null if it is gone. Throws an
  /// [SshException] if Docker refuses.
  Future<DockerContainer?> control(
      DockerContainer container, ContainerAction action) async {
    final docker = _connectedDocker;
    if (state.busy.contains(container.name)) return null;
    state = state.copyWith(busy: {...state.busy, container.name});
    try {
      await docker.control(container, action);
    } finally {
      if (ref.mounted) {
        // A reading that has already begun may still show the old state.
        await _reading;
        await refresh();
      }
      if (ref.mounted) {
        state = state.copyWith(busy: {...state.busy}..remove(container.name));
      }
    }
    if (!ref.mounted) return null;
    return state.reading?.containers
        .where((c) => c.id == container.id)
        .firstOrNull;
  }

  /// Returns once the server has started. Throws an [SshException] if it
  /// doesn't.
  Future<void> deploy(Deployment deployment) async {
    final docker = _connectedDocker;
    if (state.isDeploying) {
      throw const SshException('Wait until the current deployment has ended.');
    }
    final login = await _login(deployment.image);
    if (!ref.mounted) return;
    final plan = await docker.deploy(deployment, _server.host, login: login);
    if (!ref.mounted || _docker != docker) return;
    state = state.copyWith(job: DeployJob(plan: plan));
    if (_followed != docker) unawaited(_follow(docker, plan));
  }

  /// Without one, public images still work, so failing to fetch it must not
  /// stop the deployment.
  Future<({String username, String secret})?> _login(String image) async {
    try {
      return await ref.read(registryLoginProvider)(registryOf(image));
    } on ApiException {
      return null;
    }
  }

  Future<void> _follow(ServerDocker docker, DeployPlan plan) async {
    _followed = docker;
    final lines = <String>[];
    var step = -1;
    ({String title, String text})? result;
    String? problem;
    int? exitCode;

    void show(JobOutcome outcome) {
      if (!ref.mounted || _docker != docker) return;
      state = state.copyWith(
          job: DeployJob(
        plan: plan,
        step: outcome == JobOutcome.succeeded ? plan.steps.length : step,
        lines: [...lines],
        outcome: outcome,
        result: outcome == JobOutcome.succeeded ? result : null,
        message: outcome == JobOutcome.failed
            ? problem ??
                (exitCode == null
                    ? 'The server ended this before it was finished, for '
                        'example because it restarted.'
                    : 'The output shows what went wrong.')
            : null,
      ));
    }

    Timer? timer;
    try {
      await for (final event in docker.follow()) {
        switch (event) {
          case JobStep(:final index):
            step = index;
          case JobOutput(:final line):
            lines.add(line);
            if (lines.length > _maxLines) lines.removeAt(0);
          case JobProblem(:final message):
            problem = message;
          case JobResult(:final title, :final text):
            result = (title: title, text: text);
          case JobEnd(exitCode: final code):
            exitCode = code;
        }
        timer ??= Timer(const Duration(milliseconds: 100), () {
          timer = null;
          show(JobOutcome.running);
        });
      }
    } catch (_) {
      // The connection was lost; its owner is told through `done`.
    }
    timer?.cancel();
    // Lets a lost connection be noticed first.
    if (exitCode == null) await Future<void>.delayed(Duration.zero);
    if (_followed == docker) _followed = null;
    if (!ref.mounted || _docker != docker) return;
    show(exitCode == 0 ? JobOutcome.succeeded : JobOutcome.failed);
    await _reading;
    if (!ref.mounted) return;
    await refresh();
    await _readDiskUse();
  }

  void closeJob() {
    if (!state.isDeploying) state = state.copyWith(job: null);
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final dockerViewModelProvider = NotifierProvider.autoDispose
    .family<DockerViewModel, DockerState, int>(DockerViewModel.new);
