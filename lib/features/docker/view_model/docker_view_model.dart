import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/data/server_docker.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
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

    /// What does the steps, for the user to read.
    @Default(<JobCommand>[]) List<JobCommand> commands,
    @Default(<String>[]) List<String> lines,
    @Default(JobOutcome.running) JobOutcome outcome,

    /// Why it failed.
    String? message,

    /// Where the container can be reached.
    ({String title, String text})? result,

    /// Set if it can go on with another login.
    LoginRequest? loginRequest,

    /// What became of a login that the user typed.
    String? loginNote,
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

  /// The last deployment and its login, to try it again. They can hold
  /// passwords, so they are forgotten as soon as they are not needed.
  Deployment? _deployment;
  LoginChoice? _login;
  String? _loginNote;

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
    // Keeps the logins loaded for deployments. Not everyone may see them.
    ref.listen(connectionsViewModelProvider, (_, _) {}, onError: (_, _) {});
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

  /// Returns once the server has started. Without a [choice], the app looks for
  /// a saved login that fits. Throws an [SshException] if it doesn't start.
  Future<void> deploy(Deployment deployment, {LoginChoice? choice}) async {
    final docker = _connectedDocker;
    if (state.isDeploying) {
      throw const SshException('Wait until the current deployment has ended.');
    }
    choice ??= await _findLogin(deployment);
    final login = await _open(choice);
    if (!ref.mounted) return;
    final plan = await docker.deploy(deployment, _server.host, login: login);
    if (!ref.mounted || _docker != docker) return;
    _deployment = deployment;
    _login = choice;
    _loginNote = null;
    state = state.copyWith(job: DeployJob(plan: plan));
    if (_followed != docker) unawaited(_follow(docker, plan));
  }

  /// Starts the last deployment again, after its login was refused.
  Future<void> continueWith(LoginChoice choice) async {
    final deployment = _deployment;
    if (deployment == null) {
      throw const SshException('Start this deployment again.');
    }
    await deploy(deployment, choice: choice);
  }

  /// For an update, first the login that was used before.
  Future<LoginChoice> _findLogin(Deployment deployment) async {
    final registry = registryOf(deployment.image);
    if (ref.read(connectionsViewModelProvider).hasError) {
      ref.invalidate(connectionsViewModelProvider);
    }
    try {
      final logins = await ref.read(connectionsViewModelProvider.future);
      final earlier = state.reading?.containers
          .where((c) => c.name == deployment.name)
          .firstOrNull
          ?.registryUser;
      final login =
          (earlier == null ? null : logins.withUser(registry, earlier)) ??
              logins.bestFor(registry, namespaceOf(deployment.image));
      return login == null ? const NoLogin() : SavedLogin(login);
    } on ApiException {
      // Not everyone may use the saved logins, and public images need none.
      return const NoLogin();
    }
  }

  Future<RegistryLogin?> _open(LoginChoice choice) async {
    switch (choice) {
      case NoLogin():
        return null;
      case TypedLogin(:final username, :final secret):
        return (username: username, secret: secret);
      case SavedLogin(:final login):
        try {
          return (
            username: login.username,
            secret: await ref.read(loginSecretProvider)(login),
          );
        } on ApiException catch (e) {
          throw SshException(e.message);
        }
    }
  }

  /// Saves a login that the user typed, now that it has worked.
  Future<void> _saveLogin() async {
    final login = _login;
    final image = _deployment?.image;
    if (login is! TypedLogin || image == null) return;
    // Only once, also if the output is read again.
    _login = null;
    if (!login.isSaved) return;
    final registry = registryOf(image);
    try {
      final connections = ref.read(connectionsViewModelProvider.notifier);
      final isNew = (await ref.read(connectionsViewModelProvider.future))
              .withUser(registry, login.username) ==
          null;
      final saved = await connections.saveForRegistry(
          registry, namespaceOf(image), login.username, login.secret);
      _loginNote = isNew
          ? 'The login is saved as "${saved.name}".'
          : 'The new token of "${saved.name}" is saved. If Jenkins uses it '
              'too, run Configure Jenkins again.';
    } on ApiException catch (e) {
      _loginNote = 'The login works, but could not be saved: ${e.message}';
    }
  }

  /// Null if the registry did not refuse [plan], or if it was not started here.
  LoginRequest? _loginRequest(DeployPlan plan, int? exitCode) {
    final deployment = _deployment;
    if (exitCode != loginNeededCode ||
        deployment == null ||
        deployment.name != plan.name ||
        deployment.isUpdate != plan.isUpdate) {
      return null;
    }
    return (
      registry: registryOf(deployment.image),
      namespace: namespaceOf(deployment.image),
      username: switch (_login) {
        SavedLogin(:final login) => login.username,
        TypedLogin(:final username) => username,
        _ => null,
      },
    );
  }

  Future<void> _follow(ServerDocker docker, DeployPlan plan) async {
    _followed = docker;
    final commands = <JobCommand>[];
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
        commands: [...commands],
        outcome: outcome,
        result: outcome == JobOutcome.succeeded ? result : null,
        message: outcome == JobOutcome.failed
            ? problem ??
                (exitCode == null
                    ? 'The server ended this before it was finished, for '
                        'example because it restarted.'
                    : 'The output shows what went wrong.')
            : null,
        loginRequest:
            outcome == JobOutcome.failed ? _loginRequest(plan, exitCode) : null,
        loginNote: _loginNote,
      ));
    }

    Timer? timer;
    try {
      await for (final event in docker.follow()) {
        switch (event) {
          case JobStep(:final index):
            step = index;
            // The image has been downloaded.
            if (index == 2 && _deployment?.name == plan.name) {
              await _saveLogin();
            }
          // Later ones would come from a program.
          case JobCommand():
            if (step < 0) commands.add(event);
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
    if (state.job?.loginRequest == null) _forget();
    await _reading;
    if (!ref.mounted) return;
    await refresh();
    await _readDiskUse();
  }

  void closeJob() {
    if (state.isDeploying) return;
    _forget();
    state = state.copyWith(job: null);
  }

  void _forget() {
    _deployment = null;
    _login = null;
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final dockerViewModelProvider = NotifierProvider.autoDispose
    .family<DockerViewModel, DockerState, int>(DockerViewModel.new);
