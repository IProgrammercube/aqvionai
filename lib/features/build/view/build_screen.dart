import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/build/view/build_tab.dart';
import 'package:aqvionai/features/build/view_model/build_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Build from Git, one server per tab.
class BuildScreen extends StatelessWidget {
  const BuildScreen({super.key, required this.server, this.request = 0});

  final SavedServer server;

  /// Grows each time [server] is asked for.
  final int request;

  @override
  Widget build(BuildContext context) => ServerTabs(
        kind: WorkKind.build,
        request: request,
        title: 'Build from Git',
        theme: filesTheme,
        server: server,
        closeWarning: 'This disconnects the server. A build that runs goes on.',
        connectionOf: (id) => buildViewModelProvider(id)
            .select((s) => (status: s.status, login: s.login)),
        actions: (_, id) => [_Disconnect(tabId: id)],
        content: (tab, _) => BuildTab(tabId: tab.id, server: tab.server!),
      );
}

class _Disconnect extends ConsumerWidget {
  const _Disconnect({required this.tabId});

  final int tabId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = buildViewModelProvider(tabId);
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
