import 'package:flutter/material.dart';

import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/services/model/server_service.dart';

/// The services with what can be done with each, failed ones first.
class ServiceTable extends StatefulWidget {
  const ServiceTable({
    super.key,
    required this.services,
    required this.busy,
    required this.isEnabled,
    required this.canControl,
    required this.onControl,
    required this.onLog,
  });

  final List<ServerService> services;
  final Set<String> busy;
  final bool isEnabled;
  final bool canControl;
  final void Function(ServerService service, ServiceAction action) onControl;
  final void Function(ServerService service) onLog;

  @override
  State<ServiceTable> createState() => _ServiceTableState();
}

class _ServiceTableState extends State<ServiceTable> {
  static const _filters = [
    ServiceStatus.failed,
    ServiceStatus.running,
    ServiceStatus.stopped,
  ];

  final _search = TextEditingController();

  /// Null for all.
  ServiceStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<ServerService> get _found {
    final text = _search.text.trim().toLowerCase();
    return [
      for (final service in widget.services)
        if ((_status == null || service.status == _status) &&
            (service.name.toLowerCase().contains(text) ||
                service.description.toLowerCase().contains(text)))
          service,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    return Container(
      decoration: filesCard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 820;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 10,
                  children: [_filterChips(), _searchField()],
                ),
              ),
              for (final service in found)
                Container(
                  key: ValueKey(service.name),
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: activityLine))),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  constraints: const BoxConstraints(minHeight: 58),
                  child: isWide ? _wideRow(service) : _narrowRow(service),
                ),
              if (found.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No service found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: activityMuted)),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterChips() => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final status in [null, ..._filters])
            ChoiceChip(
              label: Text(status?.label ?? 'All'),
              selected: _status == status,
              showCheckmark: false,
              backgroundColor: Colors.white,
              selectedColor: const Color(0xFFDBEAFE),
              side: const BorderSide(color: filesBorder),
              onSelected: (_) => setState(() => _status = status),
            ),
        ],
      );

  Widget _searchField() => SizedBox(
        width: 230,
        height: 40,
        child: TextField(
          controller: _search,
          autocorrect: false,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search services',
            prefixIcon: const Icon(Icons.search_rounded, size: 19),
            contentPadding: EdgeInsets.zero,
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded, size: 17),
                    tooltip: 'Clear search',
                    onPressed: () => setState(_search.clear),
                  ),
          ),
          onChanged: (_) => setState(() {}),
        ),
      );

  /// What the user can do with [service] now.
  List<ServiceAction> _actions(ServerService service) =>
      !widget.canControl || service.isProtected
          ? const []
          : switch (service.status) {
              ServiceStatus.stopped => const [ServiceAction.start],
              ServiceStatus.failed => const [
                  ServiceAction.start,
                  // It may still be trying again by itself.
                  ServiceAction.stop,
                ],
              _ => const [ServiceAction.restart, ServiceAction.stop],
            };

  static const _labels = {
    ServiceAction.start: 'Start',
    ServiceAction.stop: 'Stop',
    ServiceAction.restart: 'Restart',
  };

  bool _isReady(ServerService service) =>
      widget.isEnabled && !widget.busy.contains(service.name);

  Widget _wideRow(ServerService service) => Row(
        spacing: 14,
        children: [
          SizedBox(width: 130, child: _badge(service)),
          Expanded(flex: 3, child: _name(service, service.description)),
          Expanded(
            flex: 2,
            child: Text(_details(service),
                style: const TextStyle(fontSize: 13, color: activityMuted)),
          ),
          // Keeps the columns in line, whichever buttons a row has.
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 270),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.end,
              spacing: 8,
              children: [
                for (final action in _actions(service))
                  TextButton(
                    style: action == ServiceAction.stop
                        ? TextButton.styleFrom(foregroundColor: filesRed)
                        : null,
                    onPressed: _isReady(service)
                        ? () => widget.onControl(service, action)
                        : null,
                    child: Text(_labels[action]!),
                  ),
                OutlinedButton(
                  onPressed: widget.isEnabled ? () => widget.onLog(service) : null,
                  child: const Text('View log'),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _narrowRow(ServerService service) => Row(
        spacing: 8,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                _name(service, _details(service)),
                _badge(service),
              ],
            ),
          ),
          PopupMenuButton<ServiceAction?>(
            enabled: widget.isEnabled,
            tooltip: 'Actions for ${service.name}',
            color: Colors.white,
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: () => widget.onLog(service),
                child: const Text('View log'),
              ),
              for (final action in _actions(service))
                PopupMenuItem(
                  enabled: _isReady(service),
                  onTap: () => widget.onControl(service, action),
                  child: Text(_labels[action]!,
                      style: action == ServiceAction.stop
                          ? const TextStyle(color: filesRed)
                          : null),
                ),
            ],
          ),
        ],
      );

  Widget _name(ServerService service, String details) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: 6,
            children: [
              Flexible(
                child: Text(service.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              if (service.isProtected)
                const Tooltip(
                  message: 'Protected: the server needs it to stay reachable',
                  child: Icon(Icons.lock_outline_rounded,
                      size: 15, color: activityMuted),
                ),
            ],
          ),
          if (details.isNotEmpty)
            Text(details,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 12.5, color: activityMuted)),
        ],
      );

  static String _details(ServerService service) => [
        if (service.runningFor case final time?)
          time.inMinutes < 1 ? 'Just started' : 'For ${formatUptime(time)}',
        if (service.startsWithServer case final starts?)
          starts ? 'Starts with the server' : 'Not started with the server',
      ].join(' · ');

  Widget _badge(ServerService service) {
    if (widget.busy.contains(service.name)) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 7,
        children: [
          SizedBox.square(
              dimension: 13,
              child: CircularProgressIndicator(strokeWidth: 2)),
          Text('Working', style: TextStyle(fontSize: 13)),
        ],
      );
    }
    final (icon, color) = switch (service.status) {
      ServiceStatus.failed => (Icons.error_rounded, filesRed),
      ServiceStatus.changing => (Icons.sync_rounded, const Color(0xFFB45309)),
      ServiceStatus.running => (
          Icons.check_circle_rounded,
          const Color(0xFF15803D)
        ),
      ServiceStatus.finished => (Icons.done_rounded, activityMuted),
      ServiceStatus.stopped => (Icons.stop_circle_outlined, activityMuted),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        Icon(icon, size: 17, color: color),
        Text(service.status.label,
            style: TextStyle(
                color: color, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}
