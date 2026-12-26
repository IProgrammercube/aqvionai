import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

/// The way from the top of the server to the open folder, with the folders on
/// each level.
class FolderTree extends StatelessWidget {
  const FolderTree({
    super.key,
    required this.tree,
    required this.folder,
    required this.onOpen,
  });

  /// Names of the folders inside each folder.
  final Map<String, List<String>> tree;
  final String folder;
  final ValueChanged<String> onOpen;

  /// Rows from [path] down, opened only where [folder] is.
  Iterable<({String path, String name, int level})> _rows(
      String path, String name, int level) sync* {
    yield (path: path, name: name, level: level);
    final isOpen =
        path == '/' || folder == path || folder.startsWith('$path/');
    if (!isOpen) return;
    for (final child in tree[path] ?? const <String>[]) {
      yield* _rows(remotePath(path, child), child, level + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows('/', '/ (root)', 1).toList();
    return Container(
      width: 250,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(10, 16, 10, 16),
          itemCount: rows.length + 2,
          itemBuilder: (context, index) {
            if (index == 0) {
              return const Padding(
                padding: EdgeInsets.fromLTRB(8, 0, 8, 10),
                child: Text('Folders',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              );
            }
            if (index == 1) return _row(context, '/', 'This server', 0, false);
            final row = rows[index - 2];
            return _row(context, row.path, row.name, row.level,
                row.path == folder);
          },
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String path, String name, int level,
      bool isSelected) {
    return Semantics(
      selected: isSelected,
      child: Material(
        color: isSelected
            ? Theme.of(context).colorScheme.surfaceContainerHighest
            : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: () => onOpen(path),
          child: Padding(
            // Deep folders stay readable: the indent stops growing.
            padding: EdgeInsets.fromLTRB(
                8 + 16.0 * level.clamp(0, 7), 10, 8, 10),
            child: Row(
              spacing: 8,
              children: [
                const Icon(Icons.folder_rounded, size: 19, color: filesFolder),
                Expanded(
                  child: Text(name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The open folder's path, each part of which can be opened.
class PathBar extends StatelessWidget {
  const PathBar({super.key, required this.folder, required this.onOpen});

  final String folder;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final names = folder == '/' ? <String>[] : folder.substring(1).split('/');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: filesBorder),
      ),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_upward_rounded, size: 20),
            tooltip: 'Up one folder',
            onPressed:
                folder == '/' ? null : () => onOpen(remoteParent(folder)),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.folder_rounded, size: 19, color: filesFolder),
          const SizedBox(width: 6),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // The end of a long path matters most.
              reverse: names.length > 3,
              child: Row(
                children: [
                  _part('This server', '/', isLast: names.isEmpty),
                  for (var i = 0; i < names.length; i++) ...[
                    const Text('›'),
                    _part(names[i], '/${names.take(i + 1).join('/')}',
                        isLast: i == names.length - 1),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _part(String name, String path, {required bool isLast}) => TextButton(
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF0F172A),
          disabledForegroundColor: const Color(0xFF0F172A),
          padding: const EdgeInsets.symmetric(horizontal: 8),
          minimumSize: const Size(0, 36),
        ),
        onPressed: isLast ? null : () => onOpen(path),
        child: Text(name,
            style: TextStyle(
                fontWeight: isLast ? FontWeight.w700 : FontWeight.w400)),
      );
}
