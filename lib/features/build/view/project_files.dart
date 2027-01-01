import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/model/project_folder.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

const _dark = Color(0xFF0F172A);
const _darkLine = Color(0xFF334155);
const _darkMuted = Color(0xFF94A3B8);
const _folderBlue = Color(0xFF60A5FA);

/// Up to this many files, all folders are open at first. Otherwise only the
/// top one is, so that a missing Dockerfile is in sight.
const _fewFiles = 12;

/// The folders and files of the checked code: a tree, and next to it, if there
/// is room, what is in the chosen folder. Give it a key for each repository.
class ProjectFiles extends StatefulWidget {
  const ProjectFiles({
    super.key,
    required this.code,
    required this.isRefreshing,
    required this.onRefresh,
    this.error,
  });

  final CheckedCode code;
  final bool isRefreshing;

  /// Null while it is not possible.
  final VoidCallback? onRefresh;
  final String? error;

  @override
  State<ProjectFiles> createState() => _ProjectFilesState();
}

class _ProjectFilesState extends State<ProjectFiles> {
  final _scroll = ScrollController();
  late ProjectFolder _top = _sort();
  late final Set<String> _open = {
    '',
    if (widget.code.files.length <= _fewFiles)
      for (final file in widget.code.files) ..._parentsOf(file),
  };
  String _chosen = '';

  /// What the last refresh has brought.
  Set<String> _added = const {};
  String? _news;

  ProjectFolder _sort() {
    final CheckedCode(:source, :files) = widget.code;
    return ProjectFolder.of(
        source.folder.isEmpty
            ? repositoryName(source.address)
            : source.folder.split('/').last,
        files);
  }

  /// Such as `src` and `src/main` for `src/main/App.java`.
  static Iterable<String> _parentsOf(String file) sync* {
    for (var i = file.indexOf('/'); i > 0; i = file.indexOf('/', i + 1)) {
      yield file.substring(0, i);
    }
  }

  /// Names up to three files, and only counts more.
  static String _namesOf(Set<String> files) => files.length > 3
      ? '${files.length} files'
      : files.map((file) => cleanServerText(file.split('/').last)).join(', ');

  @override
  void didUpdateWidget(ProjectFiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    final earlier = oldWidget.code;
    final code = widget.code;
    if (identical(earlier.files, code.files)) return;
    _top = _sort();
    _added = code.files.toSet().difference(earlier.files.toSet());
    final removed = earlier.files.toSet().difference(code.files.toSet());
    _news = _added.isEmpty && removed.isEmpty
        ? earlier.commit == code.commit
            ? 'Nothing new. These are the newest files.'
            : 'Updated. No files were added or removed.'
        : 'Updated: ${[
            if (_added.isNotEmpty) '${_namesOf(_added)} added',
            if (removed.isNotEmpty) '${_namesOf(removed)} removed',
          ].join(', ')}.';
    // A few new files are shown where they are.
    if (_added.length <= _fewFiles) {
      for (final file in _added) {
        _open.addAll(_parentsOf(file));
      }
    }
    if (_top.find(_chosen) == null) _chosen = '';
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// In the tree, a second tap closes a folder.
  void _tapTree(ProjectFolder folder) => setState(() {
        if (!_open.add(folder.path) && _chosen == folder.path) {
          _open.remove(folder.path);
        }
        _chosen = folder.path;
      });

  void _show(String path) => setState(() {
        _open
          ..addAll(_parentsOf('$path/'))
          ..add(path);
        _chosen = path;
      });

  @override
  Widget build(BuildContext context) {
    final code = widget.code;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          runSpacing: 8,
          children: [
            const Text('Project files',
                style: TextStyle(fontWeight: FontWeight.w700)),
            OutlinedButton.icon(
              onPressed: widget.onRefresh,
              icon: widget.isRefreshing
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Refresh'),
            ),
          ],
        ),
        if (widget.error case final error?)
          SelectableText(error,
              style: const TextStyle(color: filesRed, height: 1.4))
        else if (_news case final news? when !widget.isRefreshing)
          Text(news,
              style: const TextStyle(color: installerMuted, fontSize: 13)),
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 600
              ? _tree(320)
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    Expanded(child: _tree(400)),
                    Expanded(child: _folderView(_top.find(_chosen)!, 400)),
                  ],
                ),
        ),
        if (code.files.length >= mostFiles)
          const Text('Only the first $mostFiles files are shown.',
              style: TextStyle(color: installerMuted, fontSize: 13)),
      ],
    );
  }

  Widget _tree(double height) {
    final rows = <Widget Function()>[];
    void add(ProjectFolder folder, int depth) {
      rows.add(() => _treeFolder(folder, depth));
      if (!_open.contains(folder.path)) return;
      for (final child in folder.folders) {
        add(child, depth + 1);
      }
      for (final file in folder.files) {
        rows.add(() => _treeFile(file, depth + 1,
            isNew: _added.contains(folder.pathOf(file))));
      }
      if (depth == 0 && widget.code.dockerfile == null) {
        rows.add(() => _treeFile('Dockerfile', 1, isMissing: true));
      }
    }

    add(_top, 0);
    return Material(
      color: _dark,
      borderRadius: BorderRadius.circular(12),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height),
        child: Scrollbar(
          controller: _scroll,
          child: ListView.builder(
            controller: _scroll,
            primary: false,
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(vertical: 10),
            itemExtent: 32,
            itemCount: rows.length,
            itemBuilder: (context, index) => rows[index](),
          ),
        ),
      ),
    );
  }

  Widget _treeRow(int depth, List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          children: [
            for (var i = 0; i < depth; i++)
              Container(
                width: 14,
                margin: const EdgeInsets.only(left: 2),
                decoration: const BoxDecoration(
                    border: Border(left: BorderSide(color: _darkLine))),
              ),
            ...children,
          ],
        ),
      );

  Widget _treeFolder(ProjectFolder folder, int depth) {
    final isOpen = _open.contains(folder.path);
    return Semantics(
      button: true,
      expanded: isOpen,
      child: InkWell(
        onTap: () => _tapTree(folder),
        child: Ink(
          color: folder.path == _chosen ? const Color(0xFF1E3A5F) : null,
          child: _treeRow(depth, [
            Icon(
                isOpen
                    ? Icons.keyboard_arrow_down_rounded
                    : Icons.keyboard_arrow_right_rounded,
                size: 16,
                color: _darkMuted),
            Icon(isOpen ? Icons.folder_open_rounded : Icons.folder_rounded,
                size: 17, color: _folderBlue),
            const SizedBox(width: 7),
            Expanded(child: _name(folder.name, Colors.white)),
          ]),
        ),
      ),
    );
  }

  Widget _treeFile(String name, int depth,
          {bool isNew = false, bool isMissing = false}) =>
      _treeRow(depth, [
        const SizedBox(width: 16),
        const Icon(Icons.insert_drive_file_outlined,
            size: 15, color: _darkMuted),
        const SizedBox(width: 9),
        Expanded(
            child: _name(name, isMissing ? _darkMuted : const Color(0xFFE2E8F0))),
        if (isNew) _tag('New', const Color(0xFF4ADE80)),
        if (isMissing) _tag('Missing', const Color(0xFFFDBA74)),
      ]);

  Widget _name(String name, Color color) => Text(cleanServerText(name),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: filesMono.copyWith(color: color, fontSize: 13));

  Widget _tag(String text, Color color) => Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          border: Border.all(color: color.withValues(alpha: .6)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(text,
            style: TextStyle(
                color: color, fontSize: 11, fontWeight: FontWeight.w600)),
      );

  Widget _folderView(ProjectFolder folder, double height) {
    final count = folder.folders.length + folder.files.length;
    final parent = folder.path.contains('/')
        ? folder.path.substring(0, folder.path.lastIndexOf('/'))
        : '';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: filesBorder),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: height),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
              child: Row(
                children: [
                  if (folder.path.isNotEmpty)
                    IconButton(
                      onPressed: () => _show(parent),
                      tooltip: 'Up one folder',
                      icon: const Icon(Icons.arrow_upward_rounded, size: 18),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Text(
                        cleanServerText(folder.path.isEmpty
                            ? '${folder.name}/'
                            : '${_top.name}/${folder.path}/'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: filesMono.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(count == 1 ? '1 item' : '$count items',
                      style:
                          const TextStyle(color: installerMuted, fontSize: 13)),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(
              child: ListView.builder(
                key: ValueKey(folder.path),
                primary: false,
                shrinkWrap: true,
                itemExtent: 40,
                itemCount: count,
                itemBuilder: (context, index) {
                  final isFolder = index < folder.folders.length;
                  final name = isFolder
                      ? folder.folders[index].name
                      : folder.files[index - folder.folders.length];
                  return InkWell(
                    onTap: isFolder ? () => _show(folder.pathOf(name)) : null,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Row(
                        spacing: 8,
                        children: [
                          Icon(
                              isFolder
                                  ? Icons.folder_rounded
                                  : Icons.insert_drive_file_outlined,
                              size: 17,
                              color: isFolder ? filesFolder : filesDocument),
                          Expanded(
                            child: Text(cleanServerText(name),
                                maxLines: 1, overflow: TextOverflow.ellipsis),
                          ),
                          if (!isFolder && _added.contains(folder.pathOf(name)))
                            _tag('New', const Color(0xFF15803D)),
                          Text(isFolder ? 'Folder ›' : 'File',
                              style: const TextStyle(
                                  color: installerMuted, fontSize: 13)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
