import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/files/view/file_dialogs.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';
import 'package:aqvionai/features/services/model/server_service.dart';
import 'package:aqvionai/features/services/view/log_screen.dart';
import 'package:aqvionai/features/services/view/service_table.dart';
import 'package:aqvionai/features/services/view_model/services_view_model.dart';

/// The services of one server.
class ServicesTab extends ConsumerStatefulWidget {
  const ServicesTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<ServicesTab> createState() => _ServicesTabState();
}

class _ServicesTabState extends ConsumerState<ServicesTab> {
  late final _provider = servicesViewModelProvider(widget.tabId);

  ServicesViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.start(widget.server);
    });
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

  void _openLog(String? service) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => LogScreen(
              id: (tabId: widget.tabId, service: service),
              serverName: widget.server.name)));

  Future<void> _control(ServerService service, ServiceAction action) async {
    final name = service.name;
    if (action != ServiceAction.start) {
      final isStop = action == ServiceAction.stop;
      final confirmed = await _confirm(DeleteDialog(
        title: '${isStop ? 'Stop' : 'Restart'} $name?',
        details: isStop
            ? 'Everything that uses $name stops working until you start it '
                'again.'
            : '$name is not available for a moment while it restarts.',
        action: isStop ? 'Stop' : 'Restart',
      ));
      if (!confirmed || !mounted) return;
    }
    try {
      final status = await _viewModel.control(service, action);
      if (!mounted || status == null) return;
      final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
      if (status == ServiceStatus.failed) {
        messenger.showSnackBar(SnackBar(
          content: Text(
              action == ServiceAction.stop
                  ? '$name did not stop properly.'
                  : '$name did not start. Its log shows why.',
              style: const TextStyle(color: Colors.white)),
          backgroundColor: Colors.red.shade700,
          duration: const Duration(seconds: 8),
          persist: false,
          action: SnackBarAction(
              label: 'View log',
              textColor: Colors.white,
              onPressed: () => _openLog(name)),
        ));
      } else {
        messenger.showSnackBar(SnackBar(
            content: Text(switch (action) {
          ServiceAction.start => '$name was started.',
          ServiceAction.stop => '$name was stopped.',
          ServiceAction.restart => '$name was restarted.',
        })));
      }
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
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

    final services = state.services;
    final isConnected = state.status == ConnectionStatus.connected;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!isConnected) ...[_offline(state), const SizedBox(height: 16)],
        if (state.problem case final problem?) ...[
          ConnectionNoticeBar(notice: (text: problem, isError: true)),
          const SizedBox(height: 16),
        ],
        _heading(state, isConnected),
        const SizedBox(height: 16),
        if (services != null) ...[
          if (!state.canControl) ...[
            const ConnectionNoticeBar(notice: (
              text: 'You can look, but not start or stop services: that needs '
                  'a user with sudo without a password. Some log entries may '
                  'be missing too.',
              isError: false,
            )),
            const SizedBox(height: 16),
          ],
          ServiceTable(
            services: services,
            busy: state.busy,
            isEnabled: isConnected,
            canControl: state.canControl,
            onControl: _control,
            onLog: (service) => _openLog(service.name),
          ),
        ] else if (isConnected && state.problem == null)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _offline(ServicesState state) {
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

  Widget _heading(ServicesState state, bool isConnected) {
    int count(ServiceStatus status) =>
        state.services?.where((s) => s.status == status).length ?? 0;
    final failed = count(ServiceStatus.failed);
    return Wrap(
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
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
            if (state.services == null)
              Text(state.login, style: const TextStyle(color: activityMuted))
            else
              Text.rich(
                TextSpan(children: [
                  TextSpan(
                      text: failed == 0 ? 'None failed' : '$failed failed',
                      style: failed == 0
                          ? null
                          : const TextStyle(
                              color: filesRed, fontWeight: FontWeight.w700)),
                  TextSpan(
                      text: ' · ${count(ServiceStatus.running)} running'
                          ' · ${count(ServiceStatus.stopped)} stopped'),
                ]),
                style: const TextStyle(color: activityMuted),
              ),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.article_outlined, size: 19),
              label: const Text('Server log'),
              onPressed: isConnected ? () => _openLog(null) : null,
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.refresh_rounded, size: 19),
              label: const Text('Refresh'),
              onPressed: isConnected ? _viewModel.refresh : null,
            ),
          ],
        ),
      ],
    );
  }
}
