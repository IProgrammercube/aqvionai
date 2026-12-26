import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';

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

  Future<void> _delete(SavedServer server) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove server?"),
        content: Text(
          "\"${server.name}\" (${server.host}) will be removed from your list. "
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
    return Scaffold(
      backgroundColor: const Color(0xFF1F2937),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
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
        backgroundColor: const Color(0xFF4F46E5),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text("Add Server"),
        onPressed: _addServer,
      ),
      body: _body(),
    );
  }

  Widget _body() {
    return switch (ref.watch(serverListViewModelProvider)) {
      AsyncError(:final error) => _message(
          error is ApiException ? error.message : "Something went wrong.",
          action: ElevatedButton(
            onPressed: () => ref.invalidate(serverListViewModelProvider),
            child: const Text("Try again"),
          ),
        ),
      AsyncValue(value: final servers?) when servers.isEmpty => _message(
          "No servers yet. Add your first server to get started."),
      AsyncValue(value: final servers?) => RefreshIndicator(
          onRefresh: _viewModel.refresh,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            // Leaves room for the Add Server button below the last item.
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
            itemCount: servers.length,
            itemBuilder: (context, index) => _serverCard(servers[index]),
          ),
        ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _message(String text, {Widget? action}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            if (action != null) ...[const SizedBox(height: 16), action],
          ],
        ),
      ),
    );
  }

  Widget _serverCard(SavedServer server) {
    final details = [
      "${server.username}@${server.host}  port ${server.port}",
      if (server.group != null) "Group: ${server.group}",
      if (server.description != null) server.description!,
      if (server.tags.isNotEmpty) "Tags: ${server.tags.join(", ")}",
    ];
    return Card(
      color: const Color(0xFF374151),
      child: ListTile(
        leading: const Icon(Icons.dns, color: Colors.white),
        title: Text(server.name, style: const TextStyle(color: Colors.white)),
        subtitle: Text(
          details.join("\n"),
          style: const TextStyle(color: Colors.white70),
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline, color: Colors.white70),
          tooltip: "Remove",
          onPressed: () => _delete(server),
        ),
      ),
    );
  }
}
