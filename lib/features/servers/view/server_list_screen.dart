import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/access/view/request_access_dialog.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/server_card.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

final _theme = serversTheme.copyWith(
  // Equally high buttons on computers and phones.
  visualDensity: VisualDensity.standard,
  colorScheme: serversTheme.colorScheme.copyWith(primary: serverCardBlue),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: serverCardBlue,
      foregroundColor: Colors.white,
      textStyle: _buttonText,
      minimumSize: const Size(0, 44),
      shape: _buttonShape,
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: serversText,
      backgroundColor: Colors.white,
      textStyle: _buttonText,
      side: const BorderSide(color: Color(0xFFCBD0DA)),
      padding: const EdgeInsets.symmetric(horizontal: 18),
      minimumSize: const Size(0, 44),
      shape: _buttonShape,
    ),
  ),
);
final _buttonText = serversTheme.textTheme.labelLarge!
    .copyWith(fontSize: 14, fontWeight: FontWeight.w600);
final _buttonShape =
    RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));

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

  void _work(WorkKind kind, SavedServer server) =>
      ref.read(workspaceProvider.notifier).open(kind, server: server);

  Future<void> _requestAccess(SavedServer server) async {
    final sent = await showDialog<bool>(
      context: context,
      builder: (_) => Theme(
        data: serversTheme,
        child: RequestAccessDialog(server: server),
      ),
    );
    if (sent == true && mounted) await _viewModel.refresh();
  }

  Future<void> _delete(SavedServer server) async {
    final isShared = ref.read(accountProvider).value?.role != null;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove server?"),
        content: Text(
          "\"${server.name}\" (${server.host}) will be removed "
          "${isShared ? "for everyone in your organisation" : "from your list"}. "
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
    final servers = ref.watch(serverListViewModelProvider);
    return Theme(
      data: _theme,
      child: Scaffold(
        body: Column(
          children: [
            _header(servers.value?.length),
            Expanded(child: _body(servers)),
          ],
        ),
      ),
    );
  }

  /// The same width for the header and the cards below it.
  Widget _centered(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1108),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: child,
          ),
        ),
      );

  Widget _header(int? count) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: serversLine)),
      ),
      child: SafeArea(
        bottom: false,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 76),
          child: _centered(
            Row(
              spacing: 12,
              children: [
                if (Navigator.canPop(context))
                  Tooltip(
                    message: "Back",
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        fixedSize: const Size(44, 44),
                        minimumSize: Size.zero,
                        padding: EdgeInsets.zero,
                      ),
                      onPressed: () => Navigator.maybePop(context),
                      child: const Icon(Icons.chevron_left_rounded),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("Servers",
                          style: TextStyle(
                              fontSize: 23,
                              height: 1.2,
                              fontWeight: FontWeight.w700)),
                      if (count != null)
                        Text(
                          switch (count) {
                            0 => "No saved servers",
                            1 => "1 saved server",
                            _ => "$count saved servers",
                          },
                          style: const TextStyle(
                              fontSize: 13, color: serversMutedText),
                        ),
                    ],
                  ),
                ),
                OutlinedButton(
                  onPressed: _viewModel.refresh,
                  child: const Text("Refresh"),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(AsyncValue<List<SavedServer>> servers) {
    return switch (servers) {
      AsyncError(:final error) => _message(
          Icons.cloud_off_rounded,
          error is ApiException ? error.message : "Something went wrong.",
          action: FilledButton(
            onPressed: () => ref.invalidate(serverListViewModelProvider),
            child: const Text("Try again"),
          ),
        ),
      AsyncValue(value: final servers?) => RefreshIndicator(
          onRefresh: _viewModel.refresh,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: _centered(_cards(servers)),
          ),
        ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  /// Up to three cards next to each other, all of a row equally high.
  Widget _cards(List<SavedServer> servers) {
    const gap = 20.0;
    final canManage =
        ref.watch(accountProvider).value?.canManageServers ?? true;
    final cards = [
      for (final server in servers)
        ServerCard(
          server: server,
          onConnect: () => _work(WorkKind.terminal, server),
          onActivity: () => _work(WorkKind.activity, server),
          onFiles: () => _work(WorkKind.files, server),
          onServices: () => _work(WorkKind.services, server),
          onRequestAccess: () => _requestAccess(server),
          onRemove: canManage ? () => _delete(server) : null,
        ),
      if (canManage) AddServerCard(onTap: _addServer),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns =
            ((constraints.maxWidth + gap) / (310 + gap)).floor().clamp(1, 3);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: gap,
          children: [
            if (servers.isEmpty)
              Text(
                canManage
                    ? "No servers yet. Add your first server to get started."
                    : "No servers yet. An admin of your organisation adds them.",
                style: const TextStyle(color: serversMutedText, fontSize: 16),
              ),
            for (var i = 0; i < cards.length; i += columns)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: gap,
                  children: [
                    for (var j = i; j < i + columns; j++)
                      Expanded(
                          child: j < cards.length
                              ? cards[j]
                              : const SizedBox.shrink()),
                  ],
                ),
              ),
          ],
        );
      },
    );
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
