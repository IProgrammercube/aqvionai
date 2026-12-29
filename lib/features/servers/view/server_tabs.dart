import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_picker_dialog.dart';
import 'package:aqvionai/features/servers/view/server_tab_bar.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// A screen with one server per tab, each with its own connection. Used by
/// every feature that works on servers. It stays open in the workspace until
/// its last tab is closed.
class ServerTabs extends ConsumerStatefulWidget {
  const ServerTabs({
    super.key,
    required this.kind,
    required this.title,
    required this.theme,
    required this.connectionOf,
    required this.actions,
    required this.content,
    this.server,
    this.request = 0,
    this.allowManual = false,
    this.closeWarning =
        'This disconnects the server and ends anything running in the tab.',
  });

  final WorkKind kind;
  final String title;
  final ThemeData theme;
  final TabConnectionOf connectionOf;

  /// Buttons for the tab on screen.
  final List<Widget> Function(BuildContext context, int tabId) actions;

  /// The contents of a tab, and whether it is on screen. The others keep
  /// running behind it.
  final Widget Function(ServerTab tab, bool isActive) content;

  /// The server of the first tab. Shown again when [request] changes.
  final SavedServer? server;
  final int request;

  /// Whether a tab can be opened without a saved server.
  final bool allowManual;

  /// What closing a connected tab does.
  final String closeWarning;

  @override
  ConsumerState<ServerTabs> createState() => _ServerTabsState();
}

class _ServerTabsState extends ConsumerState<ServerTabs> {
  /// Unique in the whole app, so a new tab never gets an old tab's state.
  static int _nextId = 0;

  final List<ServerTab> _tabs = [];
  late int _activeId;

  @override
  void initState() {
    super.initState();
    _addTab(widget.server);
  }

  @override
  void didUpdateWidget(ServerTabs oldWidget) {
    super.didUpdateWidget(oldWidget);
    final server = widget.server;
    if (widget.request == oldWidget.request || server == null) return;
    final tab = _tabs.where((tab) => tab.server?.id == server.id).firstOrNull;
    tab == null ? _addTab(server) : _activeId = tab.id;
  }

  void _addTab(SavedServer? server) {
    _activeId = _nextId++;
    _tabs.add((
      id: _activeId,
      server: server,
      title: server == null ? null : _unusedTitle(server.name),
    ));
  }

  /// Numbers the tabs of a server that is open more than once.
  String _unusedTitle(String name) {
    var title = name;
    for (var number = 2; _tabs.any((tab) => tab.title == title); number++) {
      title = '$name ($number)';
    }
    return title;
  }

  Future<void> _newTab() async {
    final choice = await showDialog<ServerChoice>(
      context: context,
      builder: (_) =>
          Theme(
        data: widget.theme,
        child: ServerPickerDialog(
          title: 'Open a server in a new tab',
          allowManual: widget.allowManual,
        ),
      ),
    );
    if (choice != null && mounted) setState(() => _addTab(choice.server));
  }

  WorkspaceViewModel get _workspace => ref.read(workspaceProvider.notifier);

  bool _isConnected(ServerTab tab) =>
      ref.read(widget.connectionOf(tab.id)).status ==
      ConnectionStatus.connected;

  Future<void> _closeTab(ServerTab tab) async {
    if (_isConnected(tab) &&
        !await _confirm('Close this tab?', widget.closeWarning)) {
      return;
    }
    if (!mounted) return;
    final index = _tabs.indexOf(tab);
    if (index < 0) return;
    if (_tabs.length == 1) return _workspace.close(widget.kind);
    setState(() {
      _tabs.removeAt(index);
      if (_activeId == tab.id) {
        _activeId = _tabs[index.clamp(0, _tabs.length - 1)].id;
      }
    });
  }

  Future<bool> _confirm(String title, String message) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: widget.theme,
          child: AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text('Disconnect',
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            ],
          ),
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(widget.connectionOf(_activeId)).status;
    final isOnScreen = ref
        .watch(workspaceProvider.select((s) => s.active == widget.kind));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _workspace.minimize();
      },
      child: Theme(
        data: widget.theme,
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded),
              tooltip: 'Back, and keep this open',
              onPressed: _workspace.minimize,
            ),
            title: Text(widget.title),
            actions: [
              ConnectionStatusBadge(status: status),
              Builder(
                builder: (context) => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: widget.actions(context, _activeId)),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                ServerTabBar(
                  tabs: _tabs,
                  activeId: _activeId,
                  connectionOf: widget.connectionOf,
                  onSelect: (tab) => setState(() => _activeId = tab.id),
                  onClose: _closeTab,
                  onNew: _newTab,
                ),
                Expanded(
                  child: IndexedStack(
                    index: _tabs.indexWhere((tab) => tab.id == _activeId),
                    sizing: StackFit.expand,
                    children: [
                      for (final tab in _tabs)
                        KeyedSubtree(
                          key: ValueKey(tab.id),
                          child: widget.content(
                              tab, isOnScreen && tab.id == _activeId),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
