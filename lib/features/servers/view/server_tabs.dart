import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_picker_dialog.dart';
import 'package:aqvionai/features/servers/view/server_tab_bar.dart';

/// A screen with one server per tab, each with its own connection. Used by
/// every feature that works on servers.
class ServerTabs extends ConsumerStatefulWidget {
  const ServerTabs({
    super.key,
    required this.title,
    required this.theme,
    required this.connectionOf,
    required this.actions,
    required this.content,
    this.server,
    this.allowManual = false,
  });

  final String title;
  final ThemeData theme;
  final TabConnectionOf connectionOf;

  /// Buttons for the tab on screen.
  final List<Widget> Function(BuildContext context, int tabId) actions;

  /// The contents of a tab. Inactive tabs keep running behind the active one.
  final Widget Function(ServerTab tab, bool isActive) content;

  /// The server of the first tab.
  final SavedServer? server;

  /// Whether a tab can be opened without a saved server.
  final bool allowManual;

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

  bool _isConnected(ServerTab tab) =>
      ref.read(widget.connectionOf(tab.id)).status ==
      ConnectionStatus.connected;

  Future<void> _closeTab(ServerTab tab) async {
    if (_isConnected(tab) &&
        !await _confirm('Close this tab?',
            'This disconnects the server and ends anything running in the tab.')) {
      return;
    }
    if (!mounted) return;
    final index = _tabs.indexOf(tab);
    if (index < 0) return;
    if (_tabs.length == 1) return Navigator.pop(context);
    setState(() {
      _tabs.removeAt(index);
      if (_activeId == tab.id) {
        _activeId = _tabs[index.clamp(0, _tabs.length - 1)].id;
      }
    });
  }

  Future<void> _leave() async {
    final connected = _tabs.where(_isConnected).length;
    if (connected > 0 &&
        !await _confirm(
            'Leave this screen?',
            'This disconnects '
                '${connected > 1 ? 'all $connected servers' : 'the server'} '
                'and ends anything running there.')) {
      return;
    }
    if (mounted) Navigator.pop(context);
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

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: Theme(
        data: widget.theme,
        child: Scaffold(
          appBar: AppBar(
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
                          child: widget.content(tab, tab.id == _activeId),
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
