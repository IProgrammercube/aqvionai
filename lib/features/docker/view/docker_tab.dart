import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view/container_list.dart';
import 'package:aqvionai/features/docker/view/container_log_screen.dart';
import 'package:aqvionai/features/docker/view/deploy_form.dart';
import 'package:aqvionai/features/docker/view/deploy_progress.dart';
import 'package:aqvionai/features/docker/view_model/deploy_draft.dart';
import 'package:aqvionai/features/docker/view_model/docker_view_model.dart';
import 'package:aqvionai/features/files/view/file_dialogs.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// The containers of one server, and Simple Deploy.
class DockerTab extends ConsumerStatefulWidget {
  const DockerTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<DockerTab> createState() => _DockerTabState();
}

class _DockerTabState extends ConsumerState<DockerTab> {
  late final _provider = dockerViewModelProvider(widget.tabId);
  final _scroll = ScrollController();

  DockerViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.start(widget.server);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<T?> _ask<T>(Widget dialog) => showDialog<T>(
        context: context,
        builder: (_) => Theme(data: filesTheme, child: dialog),
      );

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    final accepted = await _ask<bool>(ChangedIdentityDialog(
        host: widget.server.host, fingerprint: fingerprint));
    if (accepted == true && mounted) {
      await _viewModel.connect(trustedFingerprint: fingerprint);
    }
  }

  /// At once, not after the notice that is still on the screen.
  void _showError(String message) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    showErrorMessage(context, message);
  }

  void _openLog(DockerContainer container) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => ContainerLogScreen(
              id: (tabId: widget.tabId, containerId: container.id),
              name: container.name)));

  Future<bool> _deploy(Deployment deployment, [LoginChoice? choice]) =>
      _start(() => _viewModel.deploy(deployment, choice: choice));

  Future<bool> _start(Future<void> Function() action) async {
    try {
      await action();
      // Its progress is at the top.
      if (mounted && _scroll.hasClients) _scroll.jumpTo(0);
      return true;
    } on SshException catch (e) {
      if (mounted) _showError(e.message);
      return false;
    }
  }

  Future<void> _showDeployDialog([DeployDraft? draft]) => _ask<void>(Builder(
        builder: (dialogContext) => Dialog(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: DeployForm(
              isEnabled: true,
              draft: draft,
              onDeploy: (deployment, choice) async {
                final started = await _deploy(deployment, choice);
                if (started && dialogContext.mounted) {
                  Navigator.pop(dialogContext);
                }
                return started;
              },
            ),
          ),
        ),
      ));

  bool _takesDraft = false;

  /// Asks where to run an image that was just built, once the server is ready.
  void _takeDraft() {
    final draft = ref.read(deployDraftProvider);
    final state = ref.read(_provider);
    final reading = state.reading;
    if (draft == null ||
        draft.serverId != widget.server.id ||
        _takesDraft ||
        state.status != ConnectionStatus.connected ||
        reading == null ||
        reading.issue != null ||
        !state.canDeploy ||
        state.isDeploying) {
      return;
    }
    _takesDraft = true;
    // A provider can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      _takesDraft = false;
      if (!mounted || ref.read(deployDraftProvider) != draft) return;
      ref.read(deployDraftProvider.notifier).clear();
      final earlier = reading.containers
          .where((c) => c.image == draft.image && c.publishing != null)
          .firstOrNull;
      if (earlier != null) {
        // Replaces what runs, so the user is asked, unless they were already.
        if (draft.updates == earlier.name) {
          await _startUpdate(earlier, draft.version,
              earlier.publishing!.isPublic, _loginOf(draft));
        } else {
          await _update(earlier, version: draft.version);
        }
      } else if (draft.target case final target?) {
        await _deployDraft(draft, target);
      } else {
        await _showDeployDialog(draft);
      }
    });
  }

  LoginChoice? _loginOf(DeployDraft draft) {
    final username = draft.username;
    final login = username == null
        ? null
        : ref
            .read(connectionsViewModelProvider)
            .value
            ?.withUser(registryOf(draft.image), username);
    return login == null ? null : SavedLogin(login);
  }

  Future<void> _deployDraft(DeployDraft draft, DeployTarget target) async {
    await _deploy(
      Deployment(
        name: draft.name,
        image: draft.image,
        version: draft.version,
        publishing: (
          port: target.port,
          containerPort: draft.containerPort,
          isPublic: target.isPublic,
          dataFolder: null,
        ),
      ),
      _loginOf(draft),
    );
  }

  Future<void> _update(DockerContainer container, {String? version}) async {
    final choice = await _ask<({String version, bool isPublic, LoginChoice login})>(
        UpdateDialog(container: container, version: version));
    if (choice == null || !mounted) return;
    await _startUpdate(
        container, choice.version, choice.isPublic, choice.login);
  }

  Future<void> _startUpdate(DockerContainer container, String version,
      bool isPublic, LoginChoice? login) async {
    final earlier = container.publishing!;
    await _deploy(Deployment(
      name: container.name,
      image: container.image,
      version: version,
      publishing: (
        port: earlier.port,
        containerPort: earlier.containerPort,
        isPublic: isPublic,
        dataFolder: earlier.dataFolder,
      ),
      isUpdate: true,
    ), login);
  }

  Future<void> _control(
      DockerContainer container, ContainerAction action) async {
    final name = container.name;
    final keepsData = container.publishing?.dataFolder != null;
    final question = switch (action) {
      ContainerAction.start => null,
      ContainerAction.stop => (
          'Stop',
          'Everything that uses $name stops working until you start it again.'
        ),
      ContainerAction.restart => (
          'Restart',
          '$name is not available for a moment while it restarts.'
        ),
      ContainerAction.remove => (
          'Delete',
          keepsData
              ? 'The container is deleted. The files in its data folder and '
                  'its image stay on the server.'
              : 'The container is deleted, with files that were changed only '
                  'inside it. This can\'t be undone. Its image stays on the '
                  'server.'
        ),
    };
    if (question case (final verb, final details)?) {
      final confirmed = await _ask<bool>(DeleteDialog(
          title: '$verb $name?', details: details, action: verb));
      if (confirmed != true || !mounted) return;
    }
    try {
      final now = await _viewModel.control(container, action);
      if (!mounted) return;
      final works = switch (action) {
        ContainerAction.remove => now == null,
        ContainerAction.stop => !(now?.state.isActive ?? false),
        _ => now?.state.isWorking ?? false,
      };
      if (works) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
              content: Text(switch (action) {
            ContainerAction.start => '$name was started.',
            ContainerAction.stop => '$name was stopped.',
            ContainerAction.restart => '$name was restarted.',
            ContainerAction.remove => '$name was deleted.',
          })));
      } else if (now != null) {
        _showError('$name does not run. Its log shows why.');
      }
    } on SshException catch (e) {
      if (mounted) _showError(e.message);
    }
  }

  Future<void> _deleteAll(List<DockerContainer> stopped) async {
    final keepsData = stopped.any((c) => c.publishing?.dataFolder != null);
    final confirmed = await _ask<bool>(DeleteDialog(
      title: 'Delete ${stopped.length} stopped containers?',
      details: '${stopped.map((c) => c.name).join(', ')}\n\n'
          'They are deleted, with files that were changed only inside them. '
          'This can\'t be undone. Their images stay on the server'
          '${keepsData ? ', and so do the files in their data folders' : ''}.',
      action: 'Delete all',
    ));
    if (confirmed != true || !mounted) return;
    var count = 0;
    final problems = <String>[];
    for (final container in stopped) {
      try {
        // Docker refuses one that was started meanwhile.
        final now =
            await _viewModel.control(container, ContainerAction.remove);
        if (now == null) count++;
      } on SshException catch (e) {
        problems.add('${container.name}: ${e.message}');
      }
      if (!mounted) return;
    }
    if (problems.isNotEmpty) {
      return _showError('$count of ${stopped.length} were deleted. '
          '${problems.join(' ')}');
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          SnackBar(content: Text('$count containers were deleted.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.watch(deployDraftProvider);
    _takeDraft();
    ref.listen(_provider.select((s) => s.changedFingerprint),
        (_, fingerprint) {
      if (fingerprint != null) _askAboutChangedIdentity(fingerprint);
    });
    if (state.login.isEmpty) {
      return ServerConnectingView(
        serverName: widget.server.name,
        status: state.status,
        notice: state.notice,
        needsKey: state.needsKey,
        onChooseKey: _viewModel.pickKeyFile,
        onConnect: _viewModel.connect,
      );
    }

    final isConnected = state.status == ConnectionStatus.connected;
    final reading = state.reading;
    final hasDocker = reading != null && reading.issue == null;
    final canDeploy = isConnected && state.canDeploy && !state.isDeploying;
    return LayoutBuilder(builder: (context, constraints) {
      final isWide = constraints.maxWidth >= 1000;
      final lists = [
        if (state.job case final job?)
          DeployProgress(
              job: job,
              isConnected: isConnected,
              onClose: _viewModel.closeJob,
              onLogin: (choice) =>
                  _start(() => _viewModel.continueWith(choice))),
        if (hasDocker) ..._containers(state, reading.containers, isConnected),
      ];
      return ListView(
        controller: _scroll,
        padding: const EdgeInsets.all(20),
        children: [
          if (!isConnected) ...[_offline(state), const SizedBox(height: 16)],
          if (state.problem case final problem?) ...[
            ConnectionNoticeBar(notice: (text: problem, isError: true)),
            const SizedBox(height: 16),
          ],
          _heading(state, isConnected,
              onDeploy: hasDocker && !isWide && state.canDeploy
                  ? (canDeploy ? () => _showDeployDialog() : null, true)
                  : (null, false)),
          const SizedBox(height: 16),
          if (reading == null) ...[
            if (isConnected && state.problem == null)
              const Padding(
                padding: EdgeInsets.all(48),
                child: Center(child: CircularProgressIndicator()),
              ),
          ] else if (reading.issue case final issue?)
            _issue(issue)
          else ...[
            _figures(state, reading.containers, reading.images),
            const SizedBox(height: 16),
            if (!state.canDeploy) ...[
              const ConnectionNoticeBar(notice: (
                text: 'Deploying needs a user with sudo without a password.',
                isError: false,
              )),
              const SizedBox(height: 16),
            ],
            if (isWide && state.canDeploy)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [
                  Expanded(child: Column(spacing: 12, children: lists)),
                  SizedBox(
                    width: 380,
                    child: InstallerCard(
                      child: DeployForm(
                          isEnabled: canDeploy, onDeploy: _deploy),
                    ),
                  ),
                ],
              )
            else
              Column(spacing: 12, children: lists),
          ],
        ],
      );
    });
  }

  List<Widget> _containers(
      DockerState state, List<DockerContainer> containers, bool isConnected) {
    ContainerSection section(
            String title, String empty, Iterable<DockerContainer> shown,
            [Widget? action]) =>
        ContainerSection(
          title: title,
          empty: empty,
          action: action,
          rows: [
            for (final container in shown)
              ContainerRow(
                key: ValueKey(container.name),
                container: container,
                isBusy: state.busy.contains(container.name),
                isEnabled: isConnected,
                canUpdate: state.canDeploy && !state.isDeploying,
                // An update sets the earlier container aside, stopped.
                canDelete: !state.isDeploying,
                onLog: () => _openLog(container),
                onUpdate: () => _update(container),
                onControl: (action) => _control(container, action),
              ),
          ],
        );
    final stopped = [for (final c in containers) if (c.state.isAtRest) c];
    final deletable = [for (final c in stopped) if (c.state.canBeDeleted) c];
    return [
      section(
          'Not working',
          containers.isEmpty ? 'Nothing here yet.' : 'Everything works.',
          containers.where((c) => !c.state.isWorking && !c.state.isAtRest)),
      section(
          'Running',
          containers.isEmpty
              ? 'No containers yet. Use Deploy to run the first one.'
              : 'Nothing runs.',
          containers.where((c) => c.state.isWorking)),
      if (stopped.isNotEmpty)
        section(
          'Stopped',
          '',
          stopped,
          deletable.length < 2 || state.isDeploying
              ? null
              : TextButton.icon(
                  style: TextButton.styleFrom(foregroundColor: filesRed),
                  onPressed: isConnected && state.busy.isEmpty
                      ? () => _deleteAll(deletable)
                      : null,
                  icon: const Icon(Icons.delete_sweep_outlined, size: 20),
                  label: const Text('Delete all stopped'),
                ),
        ),
    ];
  }

  Widget _figures(
      DockerState state, List<DockerContainer> containers, int images) {
    final working = containers.where((c) => c.state.isWorking).length;
    final stopped = containers.where((c) => c.state.isAtRest).length;
    final others = containers.length - working - stopped;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        for (final (label, value, color) in [
          ('Running', '$working', installerGreen),
          ('Not working', '$others', others == 0 ? null : filesRed),
          ('Stopped', '$stopped', null),
          ('Images', '$images', null),
          (
            'Disk used',
            state.diskUse == null ? '–' : formatSize(state.diskUse!),
            null
          ),
        ])
          Container(
            width: 150,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: filesCard,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        const TextStyle(color: installerMuted, fontSize: 13)),
                Text(value,
                    style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _issue(DockerIssue issue) {
    final (title, details, button, kind) = switch (issue) {
      DockerIssue.missing => (
          'Docker is not installed',
          'Install it with the Package Installer, then come back and press '
              'Refresh.',
          'Open Package Installer',
          WorkKind.installer
        ),
      DockerIssue.stopped => (
          'Docker does not run',
          'Start the service "docker" in Services & Logs, then press Refresh.',
          'Open Services & Logs',
          WorkKind.services
        ),
      DockerIssue.denied => (
          'No right to use Docker',
          'This needs a user with sudo without a password, or one in the '
              'group "docker" of the server.',
          null,
          null
        ),
    };
    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title, style: installerTitle),
          Text(details, style: const TextStyle(color: installerMuted)),
          if (button != null)
            FilledButton(
              onPressed: () => ref
                  .read(workspaceProvider.notifier)
                  .open(kind!, server: widget.server),
              child: Text(button),
            ),
        ],
      ),
    );
  }

  Widget _offline(DockerState state) {
    final isConnecting = state.status == ConnectionStatus.connecting;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: state.notice == null
              ? const SizedBox.shrink()
              : ConnectionNoticeBar(notice: state.notice!),
        ),
        FilledButton(
          onPressed: isConnecting ? null : _viewModel.connect,
          child: Text(isConnecting ? 'Connecting...' : 'Reconnect'),
        ),
      ],
    );
  }

  /// [onDeploy] is what the button does, and whether there is one.
  Widget _heading(DockerState state, bool isConnected,
          {required (VoidCallback?, bool) onDeploy}) =>
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.server.name,
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w700)),
              Text(state.login, style: const TextStyle(color: installerMuted)),
            ],
          ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 19),
                label: const Text('Refresh'),
                onPressed: isConnected ? _viewModel.refresh : null,
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.build_outlined, size: 18),
                label: const Text('Build from Git'),
                onPressed: () => ref
                    .read(workspaceProvider.notifier)
                    .open(WorkKind.build, server: widget.server),
              ),
              if (onDeploy.$2)
                FilledButton.icon(
                  icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                  label: const Text('Deploy'),
                  onPressed: onDeploy.$1,
                ),
            ],
          ),
        ],
      );
}
