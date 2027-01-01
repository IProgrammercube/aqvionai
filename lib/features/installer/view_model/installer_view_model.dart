import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/storage/local_files.dart';
import 'package:aqvionai/features/installer/data/install_scripts.dart';
import 'package:aqvionai/features/installer/data/jenkins_setup_script.dart';
import 'package:aqvionai/features/installer/data/package_installer.dart';
import 'package:aqvionai/features/installer/model/jenkins_setup.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';

part 'installer_view_model.freezed.dart';

enum JobOutcome { running, succeeded, failed }

@freezed
abstract class InstallJob with _$InstallJob {
  const factory InstallJob({
    required JobPlan plan,

    /// Index of the step that runs, or that failed. Before the first it is -1.
    @Default(-1) int step,

    /// The latest output.
    @Default(<String>[]) List<String> lines,
    @Default(JobOutcome.running) JobOutcome outcome,

    /// Why it failed.
    String? message,

    /// What to tell the user once it has worked, such as where it is.
    @Default(<({String title, String text})>[])
    List<({String title, String text})> results,
  }) = _InstallJob;

  const InstallJob._();

  bool get isRunning => outcome == JobOutcome.running;

  double get progress => outcome == JobOutcome.succeeded
      ? 1
      : step.clamp(0, plan.steps.length) / plan.steps.length;
}

@freezed
abstract class InstallerState with _$InstallerState {
  const factory InstallerState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,

    /// Null until the server has been checked.
    ServerInfo? info,
    @Default(false) bool isChecking,

    /// Why the last check failed.
    String? problem,

    /// The running or the last job.
    InstallJob? job,
  }) = _InstallerState;
}

/// Installs and uninstalls software on one server.
class InstallerViewModel extends Notifier<InstallerState> {
  InstallerViewModel(this.tabId);

  static const _maxLines = 1000;
  static const _maxScriptBytes = 64 * 1024;

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  PackageInstaller? _installer;

  @override
  InstallerState build() {
    ref.onDispose(() => _connection?.close());
    return const InstallerState();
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
    _installer = PackageInstaller(connection);
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _installer = null;
      state = state.copyWith(
        status: ConnectionStatus.disconnected,
        isChecking: false,
        problem: null,
        notice: (
          text: state.job?.isRunning ?? false
              ? 'Disconnected from ${state.login}. The server carries on by '
                  'itself. Reconnect to see how it went.'
              : 'Disconnected from ${state.login}.',
          isError: false,
        ),
      );
    }));
    state = state.copyWith(
      status: ConnectionStatus.connected,
      login: '${_server.username}@${_server.host}',
    );
    unawaited(check());
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Reads what the server is and has, and picks up a job that is still
  /// running there.
  Future<void> check() async {
    final installer = _installer;
    if (installer == null || state.isChecking) return;
    state = state.copyWith(isChecking: true, problem: null);
    try {
      final info = await installer.inspect();
      if (!ref.mounted || _installer != installer) return;
      state = state.copyWith(info: info, isChecking: false);
      final known = state.job;
      final plan = known != null && known.isRunning
          ? known.plan
          : info.runningJob;
      if (plan != null && _followed != installer) {
        unawaited(_follow(installer, plan));
      }
    } on SshException catch (e) {
      if (!ref.mounted || _installer != installer) return;
      state = state.copyWith(isChecking: false, problem: e.message);
    }
  }

  /// Lets the user choose a script. Returns null if they cancel, and throws an
  /// [SshException] if it can't be used.
  Future<String?> chooseScript() async {
    final file = await ref.read(localFilesProvider).choose(extension: 'sh');
    if (file == null) return null;
    if (file.size > _maxScriptBytes) {
      throw const SshException('Scripts can be up to 64 KB.');
    }
    return const Utf8Decoder(allowMalformed: true)
        .bind(file.read())
        .join();
  }

  Future<void> install(ServerPackage package, InstallOptions options) =>
      _run(package, JobKind.install,
          (info) => installScript(package, info, options));

  Future<void> runOwnScript(ServerPackage package, String text) {
    if (text.length > _maxScriptBytes) {
      throw const SshException('Scripts can be up to 64 KB.');
    }
    return _run(
        package, JobKind.ownScript, (info) => ownScript(package, info, text));
  }

  /// Everything that uninstalling [package] would remove.
  Future<List<String>> previewRemoval(ServerPackage package) async =>
      _ready.$1.previewRemoval(package, _ready.$2);

  Future<void> uninstall(ServerPackage package) => _run(
      package, JobKind.uninstall, (info) => uninstallScript(package, info));

  /// Sets up the Jenkins of this server. It restarts twice.
  Future<void> configureJenkins(JenkinsSetup setup) => _run(
      ServerPackage.jenkins,
      JobKind.configure,
      (info) => jenkinsSetupScript(setup, info));

  /// Gives a user of the Jenkins at [host] a new password. It restarts once.
  Future<void> updateJenkinsPassword(
          String host, String name, String password) =>
      _run(ServerPackage.jenkins, JobKind.password,
          (info) => jenkinsPasswordScript(host, name, password, info));

  /// Finds what fills the disk.
  Future<SpaceReport> measureSpace() async => _ready.$1.measureSpace();

  Future<void> cleanUp(Set<CleanupKind> kinds) => _run(
      null, JobKind.cleanUp, (info) => cleanUpScript(info, kinds));

  (PackageInstaller, ServerInfo) get _ready {
    final installer = _installer;
    final info = state.info;
    if (installer == null || info == null) {
      throw const SshException('Not connected to the server.');
    }
    return (installer, info);
  }

  /// Returns once the server has started. Throws an [SshException] if it
  /// doesn't.
  Future<void> _run(ServerPackage? package, JobKind kind,
      InstallScript Function(ServerInfo info) build) async {
    final (installer, info) = _ready;
    if (state.job?.isRunning ?? false) {
      throw const SshException('Wait until the current job has ended.');
    }
    final script = build(info);
    final plan = (package: package, kind: kind, steps: script.steps);
    final previous = state.job;
    state = state.copyWith(job: InstallJob(plan: plan));
    try {
      await installer.launch(plan, script.text);
    } on SshException {
      if (ref.mounted) state = state.copyWith(job: previous);
      rethrow;
    }
    if (!ref.mounted || _installer != installer) return;
    unawaited(_follow(installer, plan));
  }

  /// The connection on which a job is being followed.
  PackageInstaller? _followed;

  Future<void> _follow(PackageInstaller installer, JobPlan plan) async {
    _followed = installer;
    final lines = <String>[];
    var step = -1;
    final results = <({String title, String text})>[];
    String? problem;
    int? exitCode;

    void show() {
      if (!ref.mounted || _installer != installer) return;
      state = state.copyWith(
          job: InstallJob(plan: plan, step: step, lines: [...lines]));
    }

    // After reconnecting, the earlier output stays until there is new output.
    if (!(state.job?.isRunning ?? false)) show();
    // Output can arrive faster than it can be drawn.
    Timer? timer;
    try {
      await for (final event in installer.follow()) {
        switch (event) {
          case JobStep(:final index):
            step = index;
          case JobCommand():
            break;
          case JobOutput(:final line):
            lines.add(line);
            if (lines.length > _maxLines) lines.removeAt(0);
          case JobProblem(:final message):
            problem = message;
          case JobResult(:final title, :final text):
            results.add((title: title, text: text));
          case JobEnd(exitCode: final code):
            exitCode = code;
        }
        timer ??= Timer(const Duration(milliseconds: 100), () {
          timer = null;
          show();
        });
      }
    } catch (_) {
      // The connection was lost; its owner is told through `done`.
    }
    timer?.cancel();
    if (_followed == installer) _followed = null;
    // Lets a lost connection be noticed first.
    if (exitCode == null) await Future<void>.delayed(Duration.zero);
    if (!ref.mounted || _installer != installer) return;

    final isDone = exitCode == 0;
    state = state.copyWith(
      job: InstallJob(
        plan: plan,
        step: isDone ? plan.steps.length : step,
        lines: lines,
        outcome: isDone ? JobOutcome.succeeded : JobOutcome.failed,
        results: isDone ? results : const [],
        message: isDone
            ? null
            : problem ??
                explainFailure(
                    lines.skip(lines.length > 40 ? lines.length - 40 : 0),
                    exitCode) ??
                (exitCode == null
                    ? 'The server ended this before it was finished, for '
                        'example because it restarted.'
                    : 'The output shows what went wrong.'),
      ),
    );
    await check();
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final installerViewModelProvider = NotifierProvider.autoDispose
    .family<InstallerViewModel, InstallerState, int>(InstallerViewModel.new);
