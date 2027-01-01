import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/build/data/build_scripts.dart';
import 'package:aqvionai/features/build/data/server_build.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart'
    show loginNeededCode;
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view_model/deploy_draft.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

part 'build_view_model.freezed.dart';

/// What is being built, or was last.
@freezed
abstract class BuildJob with _$BuildJob {
  const factory BuildJob({
    required BuildPlan plan,

    /// Index of the step that runs, or that failed.
    @Default(-1) int step,

    /// What does the steps, for the user to read.
    @Default(<JobCommand>[]) List<JobCommand> commands,
    @Default(<String>[]) List<String> lines,
    @Default(JobOutcome.running) JobOutcome outcome,

    /// Why it failed.
    String? message,

    /// Whether the image was started and has answered.
    @Default(false) bool isTestPassed,

    /// The HTTP status of its answer.
    int? testAnswer,

    /// What the server said during the test.
    @Default(<String>[]) List<String> testLines,

    /// Whether a login was refused.
    @Default(false) bool needsLogin,

    /// Whether the registry already has this version.
    @Default(false) bool versionExists,

    /// Whether it can be started again as it was.
    @Default(false) bool canRetry,
  }) = _BuildJob;
}

@freezed
abstract class BuildState with _$BuildState {
  const factory BuildState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,

    /// Whether the server has been looked at, and what it lacks.
    @Default(false) bool isReady,
    BuildIssue? issue,

    /// Why the server could not be looked at.
    String? problem,

    /// The code that was checked last.
    CheckedCode? code,
    BuildJob? job,

    /// What the server already has of the image of [job], and whether it has
    /// been looked at.
    DeployedImage? deployed,
    @Default(false) bool isLookedUp,

    /// What became of logins that the user typed.
    @Default(<String>[]) List<String> loginNotes,
  }) = _BuildState;

  const BuildState._();

  bool get isBuilding => job?.outcome == JobOutcome.running;
}

/// Checks code in Git and builds images from it on one server.
class BuildViewModel extends Notifier<BuildState> {
  BuildViewModel(this.tabId);

  static const _maxLines = 2000;

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  ServerBuild? _build;

  /// How the checked code was fetched, for building it. Never show it.
  LoginChoice _gitLogin = const NoLogin();

  /// The last build and its login, to try it again.
  BuildOrder? _order;
  LoginChoice? _registryLogin;

  /// Where to run the image once it is pushed. Null to leave that to the user.
  DeployTarget? _target;

  /// The port on which the image will be deployed by itself.
  int? get deployPort => _target?.port;

  /// The running build still ends with the push.
  void skipDeploying() {
    _target = null;
    _isDeployDecided = true;
  }

  /// Whether the user has answered since the build was started.
  bool _isDeployDecided = false;

  /// Whether the last image was handed over to Docker.
  bool get isDeployStarted => _isDeployStarted;
  bool _isDeployStarted = false;

  /// The container to update once the image is pushed.
  String? _updates;

  /// The version that the server had before the last image was built.
  String? _versionBefore;

  /// Whether the last image itself is on the server.
  bool get isDeployed {
    final version = state.deployed?.version;
    return version != null &&
        version == state.job?.plan.version &&
        (_isDeployStarted || version != _versionBefore);
  }

  Future<void> _lookForDeployed() async {
    final build = _build;
    final image = state.job?.plan.image;
    if (build == null || image == null) return;
    DeployedImage? found;
    try {
      found = await build.findDeployed(image);
    } catch (_) {
      // Docker itself asks again before it replaces something.
    }
    if (!ref.mounted || _build != build || state.job?.plan.image != image) {
      return;
    }
    if (!state.isLookedUp) _versionBefore = found?.version;
    state = state.copyWith(deployed: found, isLookedUp: true);
  }

  /// Whether to ask once more, now that the image is good.
  bool get asksToDeploy =>
      !_isDeployDecided &&
      _target == null &&
      state.isLookedUp &&
      !isDeployed &&
      switch (state.job) {
        BuildJob(outcome: JobOutcome.succeeded) => true,
        BuildJob(outcome: JobOutcome.running, :final isTestPassed) =>
          isTestPassed,
        _ => false,
      };

  /// Deploys the image at once, or as soon as it is pushed.
  void deployTo(DeployTarget target) => _decide(target, null);

  /// Updates what runs, at once or as soon as the image is pushed.
  void updateDeployed() {
    final deployed = state.deployed!;
    _decide((port: deployed.port, isPublic: deployed.isPublic), deployed.name);
  }

  void _decide(DeployTarget target, String? updates) {
    final job = state.job;
    _isDeployDecided = true;
    if (job?.outcome == JobOutcome.succeeded) {
      deploy(job!.plan, target: target, updates: updates);
    } else {
      _target = target;
      _updates = updates;
    }
  }

  void showDocker() =>
      ref.read(workspaceProvider.notifier).open(WorkKind.docker, server: _server);

  /// What [buildImage] would do, for the user to read.
  ({List<String> steps, List<JobCommand> commands}) explain(
          BuildOrder order, String username) =>
      (steps: buildSteps(order), commands: buildCommands(order, username));

  /// The connection on which a build is being followed.
  ServerBuild? _followed;

  @override
  BuildState build() {
    ref.onDispose(() => _connection?.close());
    // Keeps the logins loaded. Not everyone may see them.
    ref.listen(connectionsViewModelProvider, (_, _) {}, onError: (_, _) {});
    // The user may have deployed it on another screen meanwhile.
    ref.listen(workspaceProvider.select((w) => w.active), (_, active) {
      if (active == WorkKind.build &&
          state.job?.outcome == JobOutcome.succeeded) {
        unawaited(_lookForDeployed());
      }
    });
    return const BuildState();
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
    _build = ServerBuild(connection);
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _build = null;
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
    unawaited(checkServer());
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Looks at what the server has, and goes on with a build that still runs.
  Future<void> checkServer() async {
    final build = _build;
    if (build == null) return;
    state = state.copyWith(isReady: false, problem: null);
    try {
      final (:issue, :building) = await build.checkServer();
      if (!ref.mounted || _build != build) return;
      state = state.copyWith(isReady: true, issue: issue);
      // Or one whose end was missed while there was no connection.
      final plan = building ?? (state.isBuilding ? state.job!.plan : null);
      if (plan != null && _followed != build) {
        if (!state.isBuilding) {
          state = state.copyWith(job: BuildJob(plan: plan));
        }
        unawaited(_follow(build, plan));
      }
    } on SshException catch (e) {
      if (!ref.mounted || _build != build) return;
      state = state.copyWith(problem: e.message);
    }
  }

  ServerBuild get _connectedBuild =>
      _build ?? (throw const SshException('Not connected to the server.'));

  Future<({String username, String secret})?> _open(LoginChoice choice) async {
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

  /// Fetches and checks the code. Throws an [SshException] if that fails.
  Future<void> checkCode(CodeSource source, LoginChoice choice) async {
    final build = _connectedBuild;
    // A saved token must never go to another place.
    if (choice is SavedLogin &&
        hostOf(choice.login.details['address'] ?? '') !=
            hostOf(source.address)) {
      throw SshException('This login is not for ${hostOf(source.address)}. '
          'Choose another one.');
    }
    final code = await build.checkCode(source, await _open(choice));
    if (!ref.mounted) return;
    _gitLogin = choice;
    state = state.copyWith(code: code, loginNotes: const []);
    if (choice is TypedLogin && choice.isSaved) {
      await _saveGitLogin(code, choice);
    }
  }

  /// Gets the newest code from the same place. Throws an [SshException] if that
  /// fails.
  Future<void> refreshCode() async {
    final build = _connectedBuild;
    final source = state.code!.source;
    final code = await build.checkCode(source, await _open(_gitLogin));
    if (ref.mounted) state = state.copyWith(code: code);
  }

  /// Saves a login that the user typed, now that it has worked.
  Future<void> _saveGitLogin(CheckedCode code, TypedLogin typed) async {
    final address = code.source.address;
    final host = hostOf(address);
    String note;
    try {
      final logins = (await ref.read(connectionsViewModelProvider.future))
          .ofKind(ConnectionKind.git);
      final earlier = logins
          .where((login) =>
              login.username == typed.username &&
              hostOf(login.details['address'] ?? '') == host)
          .firstOrNull;
      final taken = {for (final login in logins) login.name.toLowerCase()};
      var name = typed.username;
      for (var i = 2; taken.contains(name.toLowerCase()); i++) {
        name = '${typed.username} $i';
      }
      final saved = await ref.read(connectionsViewModelProvider.notifier).save(
          ConnectionKind.git,
          earlier?.id,
          earlier?.name ?? name,
          earlier?.details ??
              {
                'provider': const {
                      'github.com': 'GitHub',
                      'gitlab.com': 'GitLab',
                      'bitbucket.org': 'Bitbucket',
                    }[host] ??
                    'Other',
                'address': address,
                'username': typed.username,
                'branch': code.branch,
              },
          typed.secret);
      _gitLogin = SavedLogin(saved);
      note = earlier == null
          ? 'The Git login is saved as "${saved.name}".'
          : 'The new token of "${saved.name}" is saved.';
    } on ApiException catch (e) {
      note = 'The Git login works, but could not be saved: ${e.message}';
    }
    if (ref.mounted) {
      state = state.copyWith(loginNotes: [...state.loginNotes, note]);
    }
  }

  /// Whether the checked code was fetched with a login, which is needed to
  /// write to the repository.
  bool get canSaveDockerfile => _gitLogin is! NoLogin;

  /// Adds the file to the repository. Throws an [SshException] if that fails.
  Future<void> saveDockerfile(String dockerfile) async {
    final build = _connectedBuild;
    final code = state.code!;
    final login = await _open(_gitLogin);
    if (login == null) {
      throw const SshException('Saving to Git needs a login.');
    }
    await build.saveDockerfile(code, dockerfile, login);
    final updated = await build.checkCode(code.source, login);
    if (ref.mounted) state = state.copyWith(code: updated);
  }

  /// Returns once the server has started to build. Throws an [SshException] if
  /// it doesn't.
  /// With a [target], the image is also deployed there once it is pushed.
  Future<void> buildImage(BuildOrder order, LoginChoice choice,
      {DeployTarget? target}) async {
    final build = _connectedBuild;
    if (state.isBuilding) {
      throw const SshException('Wait until the current build has ended.');
    }
    final login = await _open(choice);
    if (login == null) {
      throw const SshException('Pushing an image needs a login.');
    }
    final plan = await build.build(order, await _open(_gitLogin), login);
    if (!ref.mounted || _build != build) return;
    _order = order;
    _registryLogin = choice;
    _target = target;
    _isDeployDecided = _isDeployStarted = false;
    _updates = null;
    state = state.copyWith(
        job: BuildJob(plan: plan),
        deployed: null,
        isLookedUp: false,
        loginNotes: const []);
    if (_followed != build) unawaited(_follow(build, plan));
  }

  Future<void> retry() async {
    final order = _order;
    final login = _registryLogin;
    if (order != null && login != null) {
      final updates = _updates;
      await buildImage(order, login, target: _target);
      _updates = updates;
    }
  }

  Future<void> _saveRegistryLogin() async {
    final login = _registryLogin;
    final image = _order?.image;
    if (login is! TypedLogin || !login.isSaved || image == null) return;
    String note;
    try {
      final saved = await ref
          .read(connectionsViewModelProvider.notifier)
          .saveForRegistry(registryOf(image), namespaceOf(image),
              login.username, login.secret);
      _registryLogin = SavedLogin(saved);
      note = 'The registry login is saved as "${saved.name}".';
    } on ApiException catch (e) {
      note = 'The registry login works, but could not be saved: ${e.message}';
    }
    if (ref.mounted) {
      state = state.copyWith(loginNotes: [...state.loginNotes, note]);
    }
  }

  Future<void> _follow(ServerBuild build, BuildPlan plan) async {
    _followed = build;
    var shown = plan;
    final commands = <JobCommand>[];
    final lines = <String>[];
    var step = -1;
    final test = plan.steps.indexOf(testStep);
    final testLines = <String>[];
    var isTestPassed = false;
    int? testAnswer;
    String? problem;
    int? exitCode;

    void show(JobOutcome outcome) {
      if (!ref.mounted || _build != build) return;
      final failed = outcome == JobOutcome.failed;
      state = state.copyWith(
          job: BuildJob(
        plan: shown,
        step: outcome == JobOutcome.succeeded ? plan.steps.length : step,
        lines: [...lines],
        commands: [...commands],
        isTestPassed: isTestPassed,
        testAnswer: testAnswer,
        testLines: [...testLines],
        outcome: outcome,
        message: failed
            ? problem ??
                (exitCode == null
                    ? 'The server ended this before it was finished, for '
                        'example because it restarted.'
                    : 'The output shows what went wrong.')
            : null,
        needsLogin: failed && exitCode == loginNeededCode,
        versionExists: failed && exitCode == versionExistsCode,
        canRetry: _order?.image == plan.image && exitCode != versionExistsCode,
      ));
    }

    Timer? timer;
    try {
      await for (final event in build.follow()) {
        switch (event) {
          case JobStep(:final index):
            step = index;
          // Later ones would come from a program.
          case JobCommand():
            if (step < 0) commands.add(event);
          case JobOutput(:final line):
            lines.add(line);
            if (lines.length > _maxLines) lines.removeAt(0);
            if (step == test && testLines.length < 100) testLines.add(line);
          case JobProblem(:final message):
            problem = message;
          case JobResult(title: answerResult, :final text):
            testAnswer = int.tryParse(text);
          case JobResult(title: portResult, :final text):
            isTestPassed = true;
            unawaited(_lookForDeployed());
            // The real one, which can differ from what was entered.
            if (int.tryParse(text) case final port?) {
              shown = (
                name: plan.name,
                image: plan.image,
                version: plan.version,
                port: port,
                steps: plan.steps,
              );
            }
          case JobResult():
            break;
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
    if (_followed == build) _followed = null;
    if (!ref.mounted || _build != build) return;
    show(exitCode == 0 ? JobOutcome.succeeded : JobOutcome.failed);
    if (exitCode != 0) return;
    await _saveRegistryLogin();
    final target = _target;
    _target = null;
    if (!ref.mounted) return;
    if (target != null) {
      deploy(shown, target: target, updates: _updates);
    } else {
      await _lookForDeployed();
    }
  }

  /// Opens Simple Deploy with the image of [plan].
  void deploy(BuildPlan plan, {DeployTarget? target, String? updates}) {
    if (target != null) _isDeployStarted = true;
    ref.read(deployDraftProvider.notifier).offer((
      serverId: _server.id!,
      name: plan.name,
      image: plan.image,
      version: plan.version,
      containerPort: plan.port,
      username: _registryUser,
      target: target,
      updates: updates,
    ));
    showDocker();
  }

  void closeJob() {
    if (!state.isBuilding) state = state.copyWith(job: null);
  }

  /// Whose login pushed the last image, for deploying it.
  String? get _registryUser => switch (_registryLogin) {
        SavedLogin(:final login) => login.username,
        TypedLogin(:final username) => username,
        _ => null,
      };
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final buildViewModelProvider = NotifierProvider.autoDispose
    .family<BuildViewModel, BuildState, int>(BuildViewModel.new);
