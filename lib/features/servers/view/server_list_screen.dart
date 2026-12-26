import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/activity/view/activity_screen.dart';
import 'package:aqvionai/features/files/view/file_manager_screen.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

class ServerListScreen extends ConsumerStatefulWidget {
  const ServerListScreen({super.key});

  @override
  ConsumerState<ServerListScreen> createState() => _ServerListScreenState();
}

class _ServerListScreenState extends ConsumerState<ServerListScreen> {
  ServerListViewModel get _viewModel =>
      ref.read(serverListViewModelProvider.notifier);

  Future<void> _addServer() async {
    final added = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const AddServerScreen()),
    );
    if (added == true && mounted) await _viewModel.refresh();
  }

  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  Future<void> _delete(SavedServer server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove server?"),
        content: Text(
          "\"${server.name}\" (${server.host}) will be removed from your list. "
          "${server.sshKeyName == null ? "" : "Its stored SSH key will be deleted. "}"
          "The server itself is not affected.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await _viewModel.delete(server);
    } on ApiException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Servers"),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              tooltip: "Refresh",
              onPressed: () => _viewModel.refresh(),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          backgroundColor: serversPrimary,
          foregroundColor: Colors.white,
          icon: const Icon(Icons.add),
          label: const Text("Add Server"),
          onPressed: _addServer,
        ),
        body: _body(),
      ),
    );
  }

  Widget _body() {
    return switch (ref.watch(serverListViewModelProvider)) {
      AsyncError(:final error) => _message(
          Icons.cloud_off_rounded,
          error is ApiException ? error.message : "Something went wrong.",
          action: FilledButton(
            onPressed: () => ref.invalidate(serverListViewModelProvider),
            child: const Text("Try again"),
          ),
        ),
      AsyncValue(value: final servers?) when servers.isEmpty => _message(
          Icons.dns_rounded,
          "No servers yet. Add your first server to get started."),
      AsyncValue(value: final servers?) => RefreshIndicator(
          onRefresh: _viewModel.refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            // Leaves room for the Add Server button below the last item.
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: servers.length,
            itemBuilder: (context, index) => Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 900),
                child: _ServerCard(
                  server: servers[index],
                  onConnect: () =>
                      _open(TerminalScreen(server: servers[index])),
                  onActivity: () =>
                      _open(ActivityScreen(server: servers[index])),
                  onFiles: () =>
                      _open(FileManagerScreen(server: servers[index])),
                  onRemove: () => _delete(servers[index]),
                ),
              ),
            ),
          ),
        ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _message(IconData icon, String text, {Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 16,
          children: [
            Icon(icon, size: 48, color: serversPrimary),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: serversMutedText, fontSize: 16),
            ),
            ?action,
          ],
        ),
      ),
    );
  }
}

class _ServerCard extends StatelessWidget {
  const _ServerCard({
    required this.server,
    required this.onConnect,
    required this.onActivity,
    required this.onFiles,
    required this.onRemove,
  });

  final SavedServer server;
  final VoidCallback onConnect;
  final VoidCallback onActivity;
  final VoidCallback onFiles;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final cloud = [
      ?server.cloudProvider,
      ?server.cloudRegion,
      ?server.cloudInstanceId,
    ];
    final keyName = server.sshKeyName;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 14, 8, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: serversLine),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFE8EEFD),
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(Icons.dns_rounded, color: Color(0xFF2563EB)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  server.name,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
                if (server.description != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      server.description!,
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 13),
                    ),
                  ),
                const SizedBox(height: 10),
                _detail(Icons.terminal_rounded,
                    "${server.username}@${server.host}, port ${server.port}"),
                if (cloud.isNotEmpty)
                  _detail(Icons.cloud_outlined, cloud.join(", ")),
                if (server.group != null)
                  _detail(Icons.folder_outlined, server.group!),
                keyName == null
                    ? _detail(Icons.key_off_outlined, "No SSH key stored",
                        color: const Color(0xFF92400E))
                    : _detail(Icons.key_rounded, "$keyName (encrypted)",
                        color: const Color(0xFF15803D)),
                if (server.tags.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [for (final tag in server.tags) _tag(tag)],
                    ),
                  ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    FilledButton.icon(
                      icon: const Icon(Icons.terminal_rounded, size: 18),
                      label: const Text("Connect"),
                      onPressed: onConnect,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.folder_outlined, size: 18),
                      label: const Text("Files"),
                      onPressed: onFiles,
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.bar_chart_rounded, size: 18),
                      label: const Text("Activity"),
                      onPressed: onActivity,
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, color: serversMutedText),
            tooltip: "Remove",
            onPressed: onRemove,
          ),
        ],
      ),
    );
  }

  Widget _detail(IconData icon, String text,
      {Color color = serversMutedText}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }

  Widget _tag(String tag) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFEEF2FF),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        tag,
        style: const TextStyle(color: Color(0xFF4338CA), fontSize: 12),
      ),
    );
  }
}
