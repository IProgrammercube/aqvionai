import 'package:flutter/material.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Shows everything that would be removed. Returns true if the user agrees.
class UninstallDialog extends StatelessWidget {
  const UninstallDialog({
    super.key,
    required this.package,
    required this.serverName,
    required this.removed,
  });

  final ServerPackage package;
  final String serverName;

  /// Names of all packages that the server would remove.
  final List<String> removed;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Uninstall ${package.label} from $serverName?'),
        content: SizedBox(
          width: 440,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              spacing: 14,
              children: [
                Text(package.afterRemoval),
                Text(
                    removed.any((name) => name.startsWith('Folder '))
                        ? 'This is removed, with everything in the folder:'
                        : removed.length == 1
                            ? 'This package is removed:'
                            : 'These ${removed.length} packages are removed:',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxHeight: 220),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(12),
                    child: Text(removed.join('\n'),
                        style: filesMono.copyWith(color: installerMuted)),
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: filesRed),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Uninstall'),
          ),
        ],
      );
}
