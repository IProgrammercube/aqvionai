import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/features/files/model/file_details.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/files/view_model/file_manager_view_model.dart';

const filesCard = BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.all(Radius.circular(12)),
  border: Border.fromBorderSide(BorderSide(color: Color(0xFFE2E8F0))),
);
const _rowLine = Border(top: BorderSide(color: Color(0xFFE2E8F0)));

class DiskCard extends StatelessWidget {
  const DiskCard({super.key, required this.disk});

  final DiskSpace? disk;

  @override
  Widget build(BuildContext context) {
    final disk = this.disk;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: filesCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            children: [
              Text(
                disk == null
                    ? 'Disk space'
                    : 'Disk space: ${formatSize(disk.available)} available',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
              Text(disk == null
                  ? '–'
                  : '${formatSize(disk.used)} used of ${formatSize(disk.total)}'),
            ],
          ),
          LinearProgressIndicator(
            value: disk == null || disk.total == 0
                ? 0
                : (disk.used / disk.total).clamp(0, 1),
            minHeight: 9,
            borderRadius: BorderRadius.circular(5),
            color: disk != null && disk.available < disk.total * 0.1
                ? filesRed
                : filesBlue,
            backgroundColor: const Color(0xFFE2E8F0),
          ),
        ],
      ),
    );
  }
}

/// The contents of a folder. A sliver, so that large folders stay fast.
class FileTable extends StatelessWidget {
  const FileTable({
    super.key,
    required this.entries,
    required this.isArchive,
    required this.sizes,
    required this.isEnabled,
    required this.onView,
    required this.onDownload,
    required this.onDelete,
    required this.onExtract,
    required this.canMove,
    required this.onRename,
    required this.onMove,
  });

  final List<RemoteEntry> entries;

  /// Whether a file with this name can be unpacked.
  final bool Function(String name) isArchive;
  final Map<String, FolderSize> sizes;
  final bool isEnabled;
  final ValueChanged<RemoteEntry> onView;
  final ValueChanged<RemoteEntry> onDownload;
  final ValueChanged<RemoteEntry> onDelete;
  final ValueChanged<RemoteEntry> onExtract;

  /// Whether an entry can be renamed and moved.
  final bool Function(RemoteEntry entry) canMove;
  final ValueChanged<RemoteEntry> onRename;
  final ValueChanged<RemoteEntry> onMove;

  @override
  Widget build(BuildContext context) {
    return SliverLayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.crossAxisExtent >= 760;
        return DecoratedSliver(
          decoration: filesCard,
          sliver: SliverList.builder(
            itemCount: entries.isEmpty ? 2 : entries.length + 1,
            itemBuilder: (context, index) {
              if (index == 0) {
                return isWide ? _header(context) : const SizedBox(height: 4);
              }
              if (entries.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.all(28),
                  child: Center(
                    child: Text('This folder is empty.',
                        style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant)),
                  ),
                );
              }
              final entry = entries[index - 1];
              return Container(
                decoration: BoxDecoration(
                    border: isWide || index > 1 ? _rowLine : null),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
                child:
                    isWide ? _wideRow(context, entry) : _narrowRow(context, entry),
              );
            },
          ),
        );
      },
    );
  }

  Widget _columns(List<Widget> cells) => Row(
        children: [
          Expanded(flex: 27, child: cells[0]),
          Expanded(flex: 11, child: cells[1]),
          Expanded(flex: 9, child: cells[2]),
          Expanded(flex: 12, child: cells[3]),
          // Shrinks the buttons rather than cutting them off with large text.
          SizedBox(
            width: 300,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: cells[4],
            ),
          ),
        ],
      );

  Widget _header(BuildContext context) {
    final style = TextStyle(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
      fontWeight: FontWeight.w700,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
      child: _columns([
        for (final title in [
          'Name and location',
          'Type',
          'Size',
          'Modified',
          'Actions',
        ])
          Text(title, style: style),
      ]),
    );
  }

  static String _type(RemoteEntry entry) {
    final type = switch (entry.kind) {
      RemoteEntryKind.folder => 'Folder',
      RemoteEntryKind.file =>
        entry.name.endsWith('.sh') ? 'SH script' : 'File',
      RemoteEntryKind.other => entry.isLink ? 'Broken' : 'System',
    };
    return entry.isLink ? '$type link' : type;
  }

  String _size(RemoteEntry entry) {
    if (entry.isFile) return formatSize(entry.size);
    final size = sizes[entry.path];
    if (size == null) return '–';
    return '${size.isPartial ? 'over ' : ''}${formatSize(size.bytes)}';
  }

  Widget _name(BuildContext context, RemoteEntry entry, String details) {
    final canView = isEnabled && (entry.isFolder || entry.isFile);
    return InkWell(
      onTap: canView ? () => onView(entry) : null,
      borderRadius: BorderRadius.circular(6),
      child: Row(
        spacing: 10,
        children: [
          Icon(
            entry.isFolder
                ? Icons.folder_rounded
                : Icons.insert_drive_file_rounded,
            size: 21,
            color: entry.isFolder ? filesFolder : filesDocument,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(entry.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12.5,
                        color:
                            Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _wideRow(BuildContext context, RemoteEntry entry) => _columns([
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: _name(context, entry,
              entry.isFolder ? '${entry.path}/' : entry.path),
        ),
        Text(_type(entry)),
        Text(_size(entry)),
        Text(formatDate(entry.modified)),
        Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 6,
          children: [
            if (entry.isFolder || entry.isFile) ...[
              _button('View', () => onView(entry)),
              Tooltip(
                message: entry.isFolder
                    ? 'Download this folder as one packed file'
                    : 'Download this file',
                child: _button(entry.isFolder ? 'Zip' : 'Download',
                    () => onDownload(entry)),
              ),
            ],
            _button('Delete', () => onDelete(entry), color: filesRed),
            if (_moreActions(entry) case final actions
                when actions.isNotEmpty)
              _menu(entry, actions, 'More actions'),
          ],
        ),
      ]);

  Widget _button(String label, VoidCallback onPressed, {Color? color}) =>
      OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: color),
        onPressed: isEnabled ? onPressed : null,
        child: Text(label),
      );

  /// Actions that are only offered where they make sense.
  List<PopupMenuEntry<ValueChanged<RemoteEntry>>> _moreActions(
          RemoteEntry entry) =>
      [
        if (entry.isFile && isArchive(entry.name))
          PopupMenuItem(value: onExtract, child: const Text('Extract here')),
        if (canMove(entry)) ...[
          PopupMenuItem(value: onRename, child: const Text('Rename')),
          PopupMenuItem(value: onMove, child: const Text('Move to folder')),
        ],
      ];

  Widget _menu(
          RemoteEntry entry,
          List<PopupMenuEntry<ValueChanged<RemoteEntry>>> actions,
          String tooltip) =>
      PopupMenuButton<ValueChanged<RemoteEntry>>(
        enabled: isEnabled,
        tooltip: tooltip,
        color: Colors.white,
        onSelected: (action) => action(entry),
        itemBuilder: (_) => actions,
      );

  Widget _narrowRow(BuildContext context, RemoteEntry entry) => Row(
        children: [
          Expanded(
            child: _name(context, entry,
                '${_type(entry)} · ${_size(entry)} · ${formatDate(entry.modified)}'),
          ),
          _menu(
            entry,
            [
              if (entry.isFolder || entry.isFile) ...[
                PopupMenuItem(value: onView, child: const Text('View')),
                PopupMenuItem(
                    value: onDownload,
                    child:
                        Text(entry.isFolder ? 'Download as zip' : 'Download')),
              ],
              ..._moreActions(entry),
              PopupMenuItem(
                value: onDelete,
                child: const Text('Delete', style: TextStyle(color: filesRed)),
              ),
            ],
            'Actions',
          ),
        ],
      );
}

/// Progress of an upload or download.
class TransferBar extends StatelessWidget {
  const TransferBar(
      {super.key, required this.transfer, required this.onCancel});

  final Transfer transfer;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final total = transfer.total;
    final progress = '${transfer.name}: ${formatSize(transfer.done)}'
        '${total == null ? '' : ' of ${formatSize(total)}'}';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
      decoration: const BoxDecoration(color: Colors.white, border: _rowLine),
      child: Row(
        spacing: 14,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 6,
              children: [
                Text(
                  switch (transfer.kind) {
                    TransferKind.extract => 'Extracting ${transfer.name}...',
                    TransferKind.upload => 'Uploading $progress',
                    TransferKind.download => 'Downloading $progress',
                  },
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                LinearProgressIndicator(
                  value: total == null || total == 0
                      ? null
                      : (transfer.done / total).clamp(0, 1),
                ),
              ],
            ),
          ),
          if (transfer.kind != TransferKind.extract)
            TextButton(onPressed: onCancel, child: const Text('Cancel')),
        ],
      ),
    );
  }
}
