import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/files/view/file_manager_tab.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/files/view_model/file_manager_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Files of several servers, one per tab.
class FileManagerScreen extends StatelessWidget {
  const FileManagerScreen({super.key, required this.server, this.request = 0});

  final SavedServer server;

  /// Grows each time [server] is asked for.
  final int request;

  @override
  Widget build(BuildContext context) {
    return ServerTabs(
      kind: WorkKind.files,
      request: request,
      title: 'File Manager',
      theme: filesTheme,
      server: server,
      connectionOf: (id) => fileManagerViewModelProvider(id)
          .select((s) => (status: s.status, login: s.login)),
      actions: (_, id) => [_Actions(tabId: id)],
      content: (tab, _) =>
          FileManagerTab(tabId: tab.id, server: tab.server!),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.tabId});

  final int tabId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = fileManagerViewModelProvider(tabId);
    final isConnected = ref.watch(provider
        .select((s) => s.status == ConnectionStatus.connected));
    if (!isConnected) return const SizedBox.shrink();
    return IconButton(
      icon: const Icon(Icons.power_settings_new_rounded, color: filesRed),
      tooltip: 'Disconnect',
      onPressed: ref.read(provider.notifier).disconnect,
    );
  }
}
