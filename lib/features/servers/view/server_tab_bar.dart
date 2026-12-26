import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show ProviderListenable;

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

/// [server] and [title] are null when the user enters the details by hand.
typedef ServerTab = ({int id, SavedServer? server, String? title});

/// A tab's connection. [login] is empty before the first connection.
typedef TabConnection = ({ConnectionStatus status, String login});

/// Finds the connection of the tab with the given id.
typedef TabConnectionOf = ProviderListenable<TabConnection> Function(int id);

class ServerTabBar extends StatelessWidget {
  const ServerTabBar({
    super.key,
    required this.tabs,
    required this.activeId,
    required this.connectionOf,
    required this.onSelect,
    required this.onClose,
    required this.onNew,
  });

  final List<ServerTab> tabs;
  final int activeId;
  final TabConnectionOf connectionOf;
  final ValueChanged<ServerTab> onSelect;
  final ValueChanged<ServerTab> onClose;
  final VoidCallback onNew;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      height: 46,
      padding: const EdgeInsets.only(left: 12, right: 4),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.outlineVariant)),
      ),
      child: Row(
        children: [
          Flexible(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                spacing: 6,
                children: [
                  for (final tab in tabs)
                    _TabButton(
                      key: ValueKey(tab.id),
                      tab: tab,
                      connection: connectionOf(tab.id),
                      isActive: tab.id == activeId,
                      onSelect: () => onSelect(tab),
                      onClose: () => onClose(tab),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            icon: Icon(Icons.add_rounded, color: colors.onSurface),
            tooltip: 'New tab',
            onPressed: onNew,
          ),
        ],
      ),
    );
  }
}

class _TabButton extends ConsumerStatefulWidget {
  const _TabButton({
    super.key,
    required this.tab,
    required this.connection,
    required this.isActive,
    required this.onSelect,
    required this.onClose,
  });

  final ServerTab tab;
  final ProviderListenable<TabConnection> connection;
  final bool isActive;
  final VoidCallback onSelect;
  final VoidCallback onClose;

  @override
  ConsumerState<_TabButton> createState() => _TabButtonState();
}

class _TabButtonState extends ConsumerState<_TabButton> {
  @override
  void initState() {
    super.initState();
    if (widget.isActive) _scrollIntoView();
  }

  @override
  void didUpdateWidget(_TabButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _scrollIntoView();
  }

  void _scrollIntoView() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final (:status, :login) = ref.watch(widget.connection);
    final colors = Theme.of(context).colorScheme;
    final title =
        widget.tab.title ?? (login.isEmpty ? 'New connection' : login);
    return Semantics(
      selected: widget.isActive,
      button: true,
      child: Material(
        color: widget.isActive ? colors.surfaceContainerHighest : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: BorderSide(
              color: widget.isActive ? colors.primary : colors.outlineVariant),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: widget.onSelect,
          child: Padding(
            padding: const EdgeInsets.only(left: 12, right: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.circle,
                    size: 8, color: connectionStatusColor(context, status)),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.isActive ? colors.onSurface : colors.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight:
                          widget.isActive ? FontWeight.w600 : FontWeight.w400,
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close_rounded,
                      size: 15, color: colors.onSurfaceVariant),
                  tooltip: 'Close tab',
                  constraints:
                      const BoxConstraints.tightFor(width: 32, height: 32),
                  padding: EdgeInsets.zero,
                  style: IconButton.styleFrom(
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
