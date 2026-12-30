import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/free_space_dialog.dart';
import 'package:aqvionai/features/installer/view/install_form.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view/uninstall_dialog.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';

/// The software of one server: a list, or the package that was chosen.
class InstallerTab extends ConsumerStatefulWidget {
  const InstallerTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<InstallerTab> createState() => _InstallerTabState();
}

class _InstallerTabState extends ConsumerState<InstallerTab> {
  late final _provider = installerViewModelProvider(widget.tabId);
  final _scroll = ScrollController();
  ServerPackage? _chosen;
  bool _isPreviewing = false;

  InstallerViewModel get _viewModel => ref.read(_provider.notifier);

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

  Future<bool> _confirm(Widget dialog) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => Theme(data: filesTheme, child: dialog),
      ) ??
      false;

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    if (await _confirm(ChangedIdentityDialog(
            host: widget.server.host, fingerprint: fingerprint)) &&
        mounted) {
      await _viewModel.connect(trustedFingerprint: fingerprint);
    }
  }

  /// Starts a job and shows its progress, which is at the top.
  Future<void> _run(Future<void> Function() start) => _try(() async {
        await start();
        if (_scroll.hasClients) {
          await _scroll.animateTo(0,
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut);
        }
      });

  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    }
  }

  Future<void> _uninstall(ServerPackage package) => _try(() async {
        setState(() => _isPreviewing = true);
        final List<String> removed;
        try {
          removed = await _viewModel.previewRemoval(package);
        } finally {
          if (mounted) setState(() => _isPreviewing = false);
        }
        if (!mounted) return;
        if (await _confirm(UninstallDialog(
              package: package,
              serverName: widget.server.name,
              removed: removed,
            )) &&
            mounted) {
          await _run(() => _viewModel.uninstall(package));
        }
      });

  Future<void> _freeSpace(ServerInfo info) async {
    final chosen = await showDialog<Set<CleanupKind>>(
      context: context,
      builder: (_) => Theme(
        data: filesTheme,
        child: FreeSpaceDialog(
          freeBytes: info.freeBytes,
          measure: _viewModel.measureSpace,
        ),
      ),
    );
    if (chosen != null && mounted) {
      await _run(() => _viewModel.cleanUp(chosen));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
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

    final info = state.info;
    final job = state.job;
    final chosen = _chosen;
    final isConnected = state.status == ConnectionStatus.connected;
    return LayoutBuilder(
      builder: (context, constraints) {
        final progress = job == null
            ? null
            : JobProgress(
                host: widget.server.host,
                // A new job starts with new output.
                key: ValueKey(job.plan),
                job: job,
                isConnected: isConnected);
        final main = info == null
            ? null
            : chosen == null
                ? _PackageGrid(
                    info: info,
                    onChoose: (package) => setState(() => _chosen = package))
                : InstallForm(
                    key: ValueKey(chosen),
                    package: chosen,
                    server: widget.server,
                    info: info,
                    isEnabled: isConnected &&
                        !_isPreviewing &&
                        !(job?.isRunning ?? false),
                    isChecking: state.isChecking,
                    onCheck: _viewModel.check,
                    onChooseScript: _viewModel.chooseScript,
                    onInstall: (options) =>
                        _run(() => _viewModel.install(chosen, options)),
                    onRunScript: (text) =>
                        _run(() => _viewModel.runOwnScript(chosen, text)),
                    onUninstall: () => _uninstall(chosen),
                    onFreeSpace: () => _freeSpace(info),
                  );
        final isWide = constraints.maxWidth >= 900;
        return ListView(
          controller: _scroll,
          padding: const EdgeInsets.all(20),
          children: [
            if (!isConnected) ...[_offline(state), const SizedBox(height: 16)],
            if (state.problem case final problem?) ...[
              ConnectionNoticeBar(notice: (text: problem, isError: true)),
              const SizedBox(height: 16),
            ],
            _heading(state, isConnected),
            const SizedBox(height: 16),
            if (main != null && progress != null && isWide)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 20,
                children: [
                  Expanded(flex: 3, child: main),
                  Expanded(flex: 2, child: progress),
                ],
              )
            else ...[
              if (progress != null) ...[progress, const SizedBox(height: 16)],
              if (main != null)
                Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                        maxWidth: chosen == null ? double.infinity : 760),
                    child: main,
                  ),
                )
              else if (isConnected && state.problem == null)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _offline(InstallerState state) {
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

  Widget _heading(InstallerState state, bool isConnected) {
    final chosen = _chosen;
    final info = state.info;
    return Row(
      spacing: 12,
      children: [
        if (chosen != null) ...[
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'All packages',
            onPressed: () => setState(() => _chosen = null),
          ),
          PackageIcon(package: chosen, size: 46),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(chosen?.label ?? widget.server.name,
                  style: const TextStyle(
                      fontSize: 23, fontWeight: FontWeight.w700)),
              Text(
                  chosen != null
                      ? '${chosen.description} On ${widget.server.name}.'
                      : info == null
                          ? state.login
                          : '${info.system} · '
                              '${info.installed.length} of '
                              '${ServerPackage.values.length} installed',
                  style: const TextStyle(color: installerMuted)),
            ],
          ),
        ),
        if (chosen == null)
          OutlinedButton.icon(
            icon: const Icon(Icons.refresh_rounded, size: 19),
            label: const Text('Refresh'),
            onPressed:
                isConnected && !state.isChecking ? _viewModel.check : null,
          ),
      ],
    );
  }
}

class _PackageGrid extends StatelessWidget {
  const _PackageGrid({required this.info, required this.onChoose});

  final ServerInfo info;
  final ValueChanged<ServerPackage> onChoose;

  static const _gap = 14.0;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, constraints) {
          final columns =
              ((constraints.maxWidth + _gap) / (300 + _gap)).floor().clamp(1, 3);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: _gap,
            children: [
              ..._rows(columns, [
                for (final package in ServerPackage.values)
                  if (!package.isTool) package,
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 14),
                child: Text('Tools', style: installerTitle),
              ),
              ..._rows(columns, [
                for (final package in ServerPackage.values)
                  if (package.isTool) package,
              ]),
            ],
          );
        },
      );

  List<Widget> _rows(int columns, List<ServerPackage> packages) => [
        for (var i = 0; i < packages.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: _gap,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(
                    child: j < packages.length
                        ? PackageCard(
                            key: ValueKey(packages[j]),
                            package: packages[j],
                            info: info,
                            onTap: () => onChoose(packages[j]),
                          )
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ];
}
