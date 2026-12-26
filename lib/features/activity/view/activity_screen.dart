import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/features/activity/view/activity_tab.dart';
import 'package:aqvionai/features/activity/view_model/activity_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_picker_dialog.dart';
import 'package:aqvionai/features/servers/view/server_tabs.dart';

/// Asks for a server, then shows what it is doing.
Future<void> openActivity(NavigatorState navigator) => openServerScreen(
    navigator, filesTheme, (server) => ActivityScreen(server: server));

/// Live activity of several servers, one per tab.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key, required this.server});

  final SavedServer server;

  @override
  Widget build(BuildContext context) {
    return ServerTabs(
      title: 'Server Activity',
      theme: filesTheme,
      server: server,
      connectionOf: (id) => activityViewModelProvider(id)
          .select((s) => (status: s.status, login: s.login)),
      actions: (_, id) => [_Actions(tabId: id)],
      content: (tab, _) => ActivityTab(tabId: tab.id, server: tab.server!),
    );
  }
}

class _Actions extends ConsumerWidget {
  const _Actions({required this.tabId});

  final int tabId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = activityViewModelProvider(tabId);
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
