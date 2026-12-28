import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';
import 'package:aqvionai/features/terminal/view/terminal_tab_view.dart';
import 'package:aqvionai/features/terminal/view/terminal_theme.dart';
import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Terminals in tabs, so several servers can be used at the same time.
class TerminalScreen extends StatelessWidget {
  const TerminalScreen({super.key, this.server, this.request = 0});

  /// A saved server to connect to in the first tab. Without one, the user
  /// enters the details.
  final SavedServer? server;

  /// Grows each time [server] is asked for.
  final int request;

  @override
  Widget build(BuildContext context) {
    return ServerTabs(
      kind: WorkKind.terminal,
      request: request,
      title: 'Terminal',
      theme: terminalTheme,
      server: server,
      allowManual: true,
      connectionOf: (id) => terminalViewModelProvider(id)
          .select((s) => (status: s.status, login: s.login)),
      actions: (_, id) => [_TerminalActions(tabId: id)],
      content: (tab, isActive) => TerminalTabView(
          tabId: tab.id, isActive: isActive, server: tab.server),
    );
  }
}

class _TerminalActions extends ConsumerWidget {
  const _TerminalActions({required this.tabId});

  final int tabId;

  Future<void> _copyOutput(
      BuildContext context, TerminalViewModel viewModel) async {
    await Clipboard.setData(ClipboardData(text: viewModel.outputText));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Output copied')));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = terminalViewModelProvider(tabId);
    final state = ref.watch(provider);
    final viewModel = ref.read(provider.notifier);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: const Icon(Icons.copy_rounded, size: 20),
          tooltip: 'Copy output',
          onPressed: state.login.isEmpty
              ? null
              : () => _copyOutput(context, viewModel),
        ),
        IconButton(
          icon: const Icon(Icons.cleaning_services_outlined, size: 20),
          tooltip: 'Clear output',
          onPressed: state.login.isEmpty ? null : viewModel.clear,
        ),
        if (state.status == ConnectionStatus.connected)
          IconButton(
            icon: const Icon(Icons.power_settings_new_rounded,
                color: terminalRed),
            tooltip: 'Disconnect',
            onPressed: viewModel.disconnect,
          ),
      ],
    );
  }
}
