import 'package:flutter/material.dart';

import 'package:aqvionai/features/activity/model/server_activity.dart';
import 'package:aqvionai/features/activity/view/activity_cards.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

enum ProcessOrder { cpu, memory, name }

/// The running processes, the busiest first.
class ProcessTable extends StatefulWidget {
  const ProcessTable({
    super.key,
    required this.processes,
    required this.totalMemory,
    required this.isEnabled,
    required this.onStop,
  });

  final List<ServerProcess> processes;
  final int totalMemory;
  final bool isEnabled;
  final void Function(ServerProcess process, {required bool force}) onStop;

  @override
  State<ProcessTable> createState() => _ProcessTableState();
}

class _ProcessTableState extends State<ProcessTable> {
  static const _shortLength = 12;

  final _search = TextEditingController();
  ProcessOrder _order = ProcessOrder.cpu;
  bool _showAll = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<ServerProcess> get _found {
    final text = _search.text.trim().toLowerCase();
    int byMemory(ServerProcess a, ServerProcess b) =>
        b.memory.compareTo(a.memory);
    return [
      for (final process in widget.processes)
        if (text.isEmpty ||
            process.name.toLowerCase().contains(text) ||
            process.command.toLowerCase().contains(text) ||
            process.user.toLowerCase().contains(text) ||
            '${process.id}' == text)
          process,
    ]..sort((a, b) {
        final order = switch (_order) {
          ProcessOrder.cpu => (b.cpu ?? 0).compareTo(a.cpu ?? 0),
          ProcessOrder.memory => byMemory(a, b),
          ProcessOrder.name =>
            a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        };
        if (order != 0) return order;
        final memory = byMemory(a, b);
        return memory != 0 ? memory : a.id.compareTo(b.id);
      });
  }

  @override
  Widget build(BuildContext context) {
    final found = _found;
    final shown = _showAll ? found : found.take(_shortLength).toList();
    return Container(
      decoration: filesCard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    Text('Processes (${widget.processes.length})',
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [_searchField(), _orderButtons()],
                    ),
                  ],
                ),
              ),
              if (isWide) _header(),
              for (final process in shown)
                Container(
                  key: ValueKey(process.id),
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: activityLine))),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  constraints: const BoxConstraints(minHeight: 50),
                  child: isWide ? _wideRow(process) : _narrowRow(process),
                ),
              if (found.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('No process found.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: activityMuted)),
                ),
              if (found.length > _shortLength)
                Container(
                  decoration: const BoxDecoration(
                      border: Border(top: BorderSide(color: activityLine))),
                  child: TextButton(
                    onPressed: () => setState(() => _showAll = !_showAll),
                    child: Text(_showAll
                        ? 'Show fewer'
                        : 'Show all ${found.length} processes'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _searchField() => SizedBox(
        width: 230,
        height: 40,
        child: TextField(
          controller: _search,
          autocorrect: false,
          style: const TextStyle(fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Search processes',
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

  Widget _orderButtons() => SegmentedButton<ProcessOrder>(
        showSelectedIcon: false,
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: const Color(0xFFDBEAFE),
          side: const BorderSide(color: filesBorder),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
        segments: const [
          ButtonSegment(value: ProcessOrder.cpu, label: Text('CPU')),
          ButtonSegment(value: ProcessOrder.memory, label: Text('Memory')),
          ButtonSegment(value: ProcessOrder.name, label: Text('Name')),
        ],
        selected: {_order},
        onSelectionChanged: (order) => setState(() => _order = order.single),
      );

  Widget _columns(List<Widget> cells) => Row(
        spacing: 12,
        children: [
          Expanded(flex: 5, child: cells[0]),
          SizedBox(width: 64, child: cells[1]),
          Expanded(flex: 2, child: cells[2]),
          Expanded(flex: 2, child: cells[3]),
          Expanded(flex: 2, child: cells[4]),
          SizedBox(width: 40, child: cells[5]),
        ],
      );

  Widget _header() => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: _columns([
          for (final title in ['Name', 'ID', 'User', 'CPU', 'Memory', ''])
            title == 'CPU'
                ? Tooltip(
                    message: 'Share of all CPU cores together',
                    child: _headerText(title))
                : _headerText(title),
        ]),
      );

  Widget _headerText(String text) => Text(text,
      style: const TextStyle(
          fontWeight: FontWeight.w700, fontSize: 13, color: activityMuted));

  Widget _name(ServerProcess process, String details) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(process.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text(details,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5,
                  color: activityMuted,
                  fontFeatures: tabularFigures)),
        ],
      );

  Widget _wideRow(ServerProcess process) => _columns([
        Tooltip(
          message: process.command,
          waitDuration: const Duration(milliseconds: 600),
          child: _name(process, process.command),
        ),
        Text('${process.id}',
            style: const TextStyle(fontFeatures: tabularFigures)),
        Text(process.user, maxLines: 1, overflow: TextOverflow.ellipsis),
        _share(formatPercent(process.cpu), process.cpu ?? 0, activityBlue),
        _share(formatSize(process.memory),
            percent(process.memory, widget.totalMemory), activityGreen),
        _menu(process),
      ]);

  Widget _share(String text, double value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text(text, style: const TextStyle(fontFeatures: tabularFigures)),
          UsageBar(value: value, color: color, height: 4),
        ],
      );

  Widget _narrowRow(ServerProcess process) => Row(
        children: [
          Expanded(
            child: _name(
                process,
                'CPU ${formatPercent(process.cpu)} · '
                '${formatSize(process.memory)} · ${process.user}'),
          ),
          _menu(process),
        ],
      );

  Widget _menu(ServerProcess process) => !process.canStop
      ? const SizedBox.shrink()
      : PopupMenuButton<bool>(
          enabled: widget.isEnabled,
          tooltip: 'Process actions',
          color: Colors.white,
          onSelected: (force) => widget.onStop(process, force: force),
          itemBuilder: (_) => const [
            PopupMenuItem(value: false, child: Text('Stop')),
            PopupMenuItem(
              value: true,
              child: Text('Force stop', style: TextStyle(color: filesRed)),
            ),
          ],
        );
}
