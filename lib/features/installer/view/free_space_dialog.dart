import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Shows what fills the main disk. Returns what the user wants to clean.
class FreeSpaceDialog extends StatefulWidget {
  const FreeSpaceDialog({
    super.key,
    required this.freeBytes,
    required this.measure,
  });

  final int freeBytes;
  final Future<SpaceReport> Function() measure;

  @override
  State<FreeSpaceDialog> createState() => _FreeSpaceDialogState();
}

class _FreeSpaceDialogState extends State<FreeSpaceDialog> {
  late final Future<SpaceReport> _report = widget.measure();

  /// Old logs and crash reports can matter, so the user must choose them.
  final _chosen = {CleanupKind.packageCache};

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _report,
        builder: (context, snapshot) {
          final report = snapshot.data;
          final chosen = {
            for (final kind in _chosen)
              if (report?.cleanable.containsKey(kind) ?? false) kind,
          };
          final bytes = chosen.fold(
              0, (sum, kind) => sum + report!.cleanable[kind]!);
          return AlertDialog(
            title: const Text('Free up disk space'),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: snapshot.hasError
                    ? Text(switch (snapshot.error) {
                        SshException(:final message) => message,
                        _ => 'The disk could not be checked.',
                      })
                    : report == null
                        ? const Row(
                            spacing: 14,
                            children: [
                              SizedBox.square(
                                  dimension: 22,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2.5)),
                              Expanded(
                                  child: Text(
                                      'Looking for what fills the disk. This '
                                      'can take up to a minute.')),
                            ],
                          )
                        : _content(report),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(chosen.isEmpty ? 'Close' : 'Cancel'),
              ),
              if (chosen.isNotEmpty)
                FilledButton(
                  onPressed: () => Navigator.pop(context, chosen),
                  child: Text('Free up ${formatSize(bytes)}'),
                ),
            ],
          );
        },
      );

  Widget _content(SpaceReport report) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Text('${formatSize(widget.freeBytes)} is free now.'),
          const SizedBox.shrink(),
          const Text('Safe to clean',
              style: TextStyle(fontWeight: FontWeight.w700)),
          if (report.cleanable.isEmpty)
            const Text('There is nothing worth cleaning.',
                style: TextStyle(color: installerMuted)),
          for (final MapEntry(key: kind, value: bytes)
              in report.cleanable.entries)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text('${kind.label} · ${formatSize(bytes)}'),
              subtitle: Text(kind.description),
              value: _chosen.contains(kind),
              onChanged: (value) => setState(
                  () => value! ? _chosen.add(kind) : _chosen.remove(kind)),
            ),
          if (report.largest.isNotEmpty) ...[
            const SizedBox.shrink(),
            const Text('Largest folders',
                style: TextStyle(fontWeight: FontWeight.w700)),
            const Text(
              'Not cleaned by the app. If some of these are your own files, '
              'you can delete what you don\'t need in File Manager.',
              style: TextStyle(color: installerMuted, height: 1.4),
            ),
            for (final (:path, :bytes) in report.largest)
              Row(
                spacing: 12,
                children: [
                  Expanded(
                      child: Text(path,
                          style: filesMono, overflow: TextOverflow.ellipsis)),
                  Text(formatSize(bytes)),
                ],
              ),
          ],
        ],
      );
}
