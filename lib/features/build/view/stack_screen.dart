import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/build/view/stack_tab.dart';
import 'package:aqvionai/features/build/view_model/stack_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Several services of one project that run together, one server per tab.
class StackScreen extends StatelessWidget {
  const StackScreen({super.key, required this.server, this.request = 0});

  final SavedServer server;

  /// Grows each time [server] is asked for.
  final int request;

  @override
  Widget build(BuildContext context) => ServerTabs(
        kind: WorkKind.stack,
        request: request,
        title: 'Multiple Services',
        theme: filesTheme,
        server: server,
        closeWarning: 'This disconnects the server. A build that runs goes on.',
        connectionOf: (id) => stackViewModelProvider(id)
            .select((s) => (status: s.status, login: s.login)),
        actions: (_, id) => [_Disconnect(tabId: id)],
        content: (tab, _) => StackTab(tabId: tab.id, server: tab.server!),
      );
}

class _Disconnect extends ConsumerWidget {
  const _Disconnect({required this.tabId});

  final int tabId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = stackViewModelProvider(tabId);
    final isConnected = ref.watch(
        provider.select((s) => s.status == ConnectionStatus.connected));
    if (!isConnected) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.power_settings_new_rounded, color: filesRed),
      tooltip: 'Disconnect',
      onPressed: ref.read(provider.notifier).disconnect,
    );
  }
}
