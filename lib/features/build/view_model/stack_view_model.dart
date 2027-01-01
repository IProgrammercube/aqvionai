import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/build/data/build_scripts.dart'
    show versionExistsCode;
import 'package:aqvionai/features/build/data/compose_file.dart';
import 'package:aqvionai/features/build/data/server_stack.dart';
import 'package:aqvionai/features/build/data/stack_scripts.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/build/view_model/build_logins.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart'
    show loginNeededCode;
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

part 'stack_view_model.freezed.dart';

/// Where the browser finds a service.
typedef ServiceAddress = ({String service, String address});

/// A group that is being built or deployed, or was last.
@freezed
abstract class StackJob with _$StackJob {
  const factory StackJob({
    required StackPlan plan,

    /// Index of the step that runs, or that failed.
    @Default(-1) int step,
    @Default(<JobCommand>[]) List<JobCommand> commands,
    @Default(<String>[]) List<String> lines,
    @Default(JobOutcome.running) JobOutcome outcome,

    /// Why it failed.
    String? message,

    /// The HTTP status that each service has answered with.
    @Default(<String, int>{}) Map<String, int> answers,
    @Default(<ServiceAddress>[]) List<ServiceAddress> addresses,

    /// Whether a login was refused.
    @Default(false) bool needsLogin,

    /// Whether the registry already has one of the versions.
    @Default(false) bool versionExists,
    @Default(false) bool canRetry,
  }) = _StackJob;
}

@freezed
abstract class StackState with _$StackState {
  const factory StackState({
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
    StackIssue? issue,

    /// Why the server could not be looked at.
    String? problem,

    /// Those that this app has started on the server.
    @Default(<StackGroup>[]) List<StackGroup> groups,
    CheckedStack? code,
    StackJob? job,

    /// Whether to ask about deploying the group that was just pushed.
    @Default(false) bool asksToDeploy,

    /// What became of logins that the user typed.
    @Default(<String>[]) List<String> loginNotes,
  }) = _StackState;

  const StackState._();

  bool get isWorking => job?.outcome == JobOutcome.running;
}

/// Builds several services of one project and runs them together on a server.
class StackViewModel extends Notifier<StackState> {
  StackViewModel(this.tabId);

  static const _maxLines = 2000;

  /// Where the server keeps the groups.
  static const groupsFolder = stacksFolder;

  final int tabId;

  late SavedServer _server;
  SshKeyFile? _key;
  SshConnection? _connection;
  ServerStack? _stack;

  /// How the checked code was fetched, for building it. Never show it.
  LoginChoice _gitLogin = const NoLogin();

  /// The last order and its login, to go on with it.
  StackOrder? _order;
  LoginChoice? _registryLogin;

  /// What the last jobs of [_order] have told.
  final Set<String> _pushed = {};
  final Map<String, int> _ports = {};

  /// The services whose version is in the registry since the last order.
  Set<String> get pushed => {..._pushed};

  /// The connection on which a job is being followed.
  ServerStack? _followed;

  @override
  StackState build() {
    ref.onDispose(() => _connection?.close());
    // Keeps the logins loaded. Not everyone may see them.
    ref.listen(connectionsViewModelProvider, (_, _) {}, onError: (_, _) {});
    return const StackState();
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
    _stack = ServerStack(connection);
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _stack = null;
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

  /// Looks at what the server has, and goes on with a job that still runs.
  Future<void> checkServer() async {
    final stack = _stack;
    if (stack == null) return;
    state = state.copyWith(problem: null);
    try {
      final (:issue, :groups, :building) = await stack.checkServer();
      if (!ref.mounted || _stack != stack) return;
      state = state.copyWith(isReady: true, issue: issue, groups: groups);
      // Or one whose end was missed while there was no connection.
      final plan = building ?? (state.isWorking ? state.job!.plan : null);
      if (plan != null && _followed != stack) {
        if (!state.isWorking) {
          state = state.copyWith(job: StackJob(plan: plan));
        }
        unawaited(_follow(stack, plan));
      }
    } on SshException catch (e) {
      if (!ref.mounted || _stack != stack) return;
      state = state.copyWith(problem: e.message);
    }
  }

  ServerStack get _connectedStack =>
      _stack ?? (throw const SshException('Not connected to the server.'));

  /// Fetches the code and looks at each service. Throws an [SshException] if
  /// that fails.
  Future<void> checkCode(StackSource source, LoginChoice choice) async {
    final stack = _connectedStack;
    checkGitLogin(source.address, choice);
    final code = await stack.checkCode(source, await openLogin(ref, choice));
    if (!ref.mounted) return;
    _gitLogin = choice;
    state = state.copyWith(code: code, loginNotes: const []);
    if (choice is TypedLogin && choice.isSaved) {
      final (:login, :note) =
          await saveGitLogin(ref, source.address, code.branch, choice);
      if (!ref.mounted) return;
      _gitLogin = login;
      state = state.copyWith(loginNotes: [note]);
    }
  }

  /// The Compose file of [order], and what [run] would do, to be read.
  ({String file, List<String> steps, List<JobCommand> commands}) explain(
          StackOrder order, String username) =>
      (
        file: composeFile(order),
        steps: stackSteps(order),
        commands: stackCommands(order, username),
      );

  /// Whether the code was fetched with a login, which is needed to write to
  /// the repository.
  bool get canSaveToGit => _gitLogin is! NoLogin;

  /// Puts the Compose file of [order] into the repository. Throws an
  /// [SshException] if that fails.
  Future<void> saveComposeFile(StackOrder order) async {
    final stack = _connectedStack;
    final login = await openLogin(ref, _gitLogin);
    if (login == null) {
      throw const SshException('Saving to Git needs a login.');
    }
    final code = await stack.saveComposeFile(
        state.code!, composeFileForGit(order), login);
    if (ref.mounted) state = state.copyWith(code: code);
  }

  /// The Compose file of [order] with a note for those who read it in Git.
  String fileForGit(StackOrder order) => composeFileForGit(order);

  /// Returns once the server has started. Throws an [SshException] if it
  /// doesn't.
  Future<void> run(StackOrder order, LoginChoice choice) async {
    _pushed.clear();
    _ports.clear();
    await _run(order, choice);
  }

  Future<void> _run(StackOrder order, LoginChoice choice) async {
    final stack = _connectedStack;
    if (state.isWorking) {
      throw const SshException('Wait until the current job has ended.');
    }
    final login = await openLogin(ref, choice);
    if (login == null) {
      throw const SshException('The registry needs a login.');
    }
    final git = order.built.isEmpty ? null : await openLogin(ref, _gitLogin);
    final plan = await stack.run(order, _server.host, git, login);
    if (!ref.mounted || _stack != stack) return;
    _order = order;
    _registryLogin = choice;
    state = state.copyWith(
        job: StackJob(plan: plan), asksToDeploy: false, loginNotes: const []);
    if (_followed != stack) unawaited(_follow(stack, plan));
  }

  /// Goes on without what is in the registry already.
  Future<void> retry() async {
    final order = _order;
    final login = _registryLogin;
    if (order != null && login != null) {
      await _run(order.without(_pushed), login);
    }
  }

  /// Starts the group that was just pushed.
  Future<void> deploy() async {
    final order = _order;
    final login = _registryLogin;
    if (order != null && login != null) {
      await _run(order.toDeploy(_ports), login);
    }
  }

  void skipDeploying() => state = state.copyWith(asksToDeploy: false);

  /// Throws an [SshException] if the server doesn't do it.
  Future<void> control(String group, GroupAction action,
      {bool deletesData = false}) async {
    final stack = _connectedStack;
    if (state.isWorking) {
      throw const SshException('Wait until the current job has ended.');
    }
    try {
      await stack.control(group, action, deletesData: deletesData);
    } finally {
      if (ref.mounted) await checkServer();
    }
  }

  void showDocker() =>
      ref.read(workspaceProvider.notifier).open(WorkKind.docker, server: _server);

  Future<void> _follow(ServerStack stack, StackPlan plan) async {
    _followed = stack;
    final commands = <JobCommand>[];
    final lines = <String>[];
    final answers = <String, int>{};
    final addresses = <ServiceAddress>[];
    var step = -1;
    String? problem;
    int? exitCode;

    void show(JobOutcome outcome) {
      if (!ref.mounted || _stack != stack) return;
      final failed = outcome == JobOutcome.failed;
      state = state.copyWith(
          job: StackJob(
        plan: plan,
        step: outcome == JobOutcome.succeeded ? plan.steps.length : step,
        commands: [...commands],
        lines: [...lines],
        answers: {...answers},
        addresses: outcome == JobOutcome.succeeded ? [...addresses] : const [],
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
        canRetry: _order?.name == plan.name && exitCode != versionExistsCode,
      ));
    }

    void read(JobResult result) {
      final JobResult(:title, :text) = result;
      if (title.startsWith(stackPortResult)) {
        final port = int.tryParse(text);
        if (port != null) _ports[title.substring(stackPortResult.length)] = port;
      } else if (title.startsWith(stackAnswerResult)) {
        final code = int.tryParse(text);
        if (code != null) answers[title.substring(stackAnswerResult.length)] = code;
      } else if (title.startsWith(stackPushedResult)) {
        _pushed.add(title.substring(stackPushedResult.length));
      } else if (title.startsWith(stackAddressResult)) {
        addresses.add((
          service: title.substring(stackAddressResult.length),
          address: text,
        ));
      }
    }

    Timer? timer;
    try {
      await for (final event in stack.follow()) {
        switch (event) {
          case JobStep(:final index):
            step = index;
          // Later ones would come from a program.
          case JobCommand():
            if (step < 0) commands.add(event);
          case JobOutput(:final line):
            lines.add(line);
            if (lines.length > _maxLines) lines.removeAt(0);
          case JobProblem(:final message):
            problem = message;
          case JobResult():
            read(event);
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
    if (_followed == stack) _followed = null;
    if (!ref.mounted || _stack != stack) return;
    show(exitCode == 0 ? JobOutcome.succeeded : JobOutcome.failed);
    if (exitCode == 0) {
      state = state.copyWith(asksToDeploy: !plan.isDeployed && _order != null);
      await _saveRegistryLogin();
    }
    if (ref.mounted && plan.isDeployed) await checkServer();
  }

  Future<void> _saveRegistryLogin() async {
    final login = _registryLogin;
    final image = _order?.services.first.image;
    if (login is! TypedLogin || !login.isSaved || image == null) return;
    final saved = await saveRegistryLogin(ref, image, login);
    if (!ref.mounted) return;
    _registryLogin = saved.login;
    state = state.copyWith(loginNotes: [...state.loginNotes, saved.note]);
  }
}

/// One per tab, each with its own connection. Closing the tab discards its
/// view model, which closes the connection.
final stackViewModelProvider = NotifierProvider.autoDispose
    .family<StackViewModel, StackState, int>(StackViewModel.new);
