import 'package:flutter/material.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Asks for a disk and the name of a new folder on it.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    required this.title,
    required this.disks,
    required this.location,
    required this.isEnabled,
    required this.onChanged,
  });

  final String title;

  /// The best first, which is recommended.
  final List<ServerDisk> disks;
  final ServerLocation location;
  final bool isEnabled;
  final ValueChanged<ServerLocation> onChanged;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  late final _name = TextEditingController(text: widget.location.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _describe(ServerDisk disk) =>
      '${disk.mount == '/' ? 'Main disk' : disk.mount} · '
      '${formatSize(disk.freeBytes)} free'
      '${widget.disks.length > 1 && disk == widget.disks.first ? ' (recommended)' : ''}';

  @override
  Widget build(BuildContext context) {
    final location = widget.location;
    final problem = folderNameProblem(location.name);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(widget.title,
              style: const TextStyle(fontWeight: FontWeight.w700)),
          FieldPair(
            Labelled(
              label: 'Disk',
              child: DropdownButtonFormField<String>(
                initialValue: location.mount,
                isExpanded: true,
                items: [
                  for (final disk in widget.disks)
                    DropdownMenuItem(
                      value: disk.mount,
                      child: Text(_describe(disk),
                          overflow: TextOverflow.ellipsis),
                    ),
                ],
                onChanged: widget.isEnabled
                    ? (mount) => widget
                        .onChanged((mount: mount!, name: location.name))
                    : null,
              ),
            ),
            Labelled(
              label: 'Folder name',
              child: TextField(
                controller: _name,
                enabled: widget.isEnabled,
                autocorrect: false,
                decoration: InputDecoration(
                    errorText: problem, errorMaxLines: 2),
                onChanged: (name) => widget
                    .onChanged((mount: location.mount, name: name.trim())),
              ),
            ),
          ),
          if (problem == null)
            Text.rich(
              TextSpan(children: [
                const TextSpan(text: 'New folder: '),
                TextSpan(
                    text: location.path,
                    style: filesMono.copyWith(fontWeight: FontWeight.w600)),
              ]),
              style: const TextStyle(color: installerMuted),
            ),
        ],
      ),
    );
  }
}
