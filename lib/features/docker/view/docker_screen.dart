import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/docker/view/docker_tab.dart';
import 'package:aqvionai/features/docker/view_model/docker_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Containers of several servers, one server per tab.
class DockerScreen extends StatelessWidget {
  const DockerScreen({super.key, required this.server, this.request = 0});

  final SavedServer server;

  /// Grows each time [server] is asked for.
  final int request;

  @override
  Widget build(BuildContext context) {
    return ServerTabs(
      kind: WorkKind.docker,
      request: request,
      title: 'Docker',
      theme: filesTheme,
      server: server,
      closeWarning: 'This disconnects the server. Containers and a running '
          'deployment go on.',
      connectionOf: (id) => dockerViewModelProvider(id)
          .select((s) => (status: s.status, login: s.login)),
      actions: (_, id) => [_Disconnect(tabId: id)],
      content: (tab, _) => DockerTab(tabId: tab.id, server: tab.server!),
    );
  }
}

class _Disconnect extends ConsumerWidget {
  const _Disconnect({required this.tabId});

  final int tabId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = dockerViewModelProvider(tabId);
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
