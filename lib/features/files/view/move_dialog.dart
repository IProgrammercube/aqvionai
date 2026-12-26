import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

/// Lets the user browse to the folder to move [entry] into. Returns its path,
/// or null if they cancel.
class MoveDialog extends StatefulWidget {
  const MoveDialog({
    super.key,
    required this.entry,
    required this.foldersIn,
    required this.canMoveInto,
    this.note,
  });

  final RemoteEntry entry;

  /// Throws an [SshException] if the folder can't be opened.
  final Future<List<RemoteEntry>> Function(String folder) foldersIn;
  final bool Function(String folder) canMoveInto;

  /// Something the user should know before moving.
  final String? note;

  @override
  State<MoveDialog> createState() => _MoveDialogState();
}

class _MoveDialogState extends State<MoveDialog> {
  late String _folder = remoteParent(widget.entry.path);
  List<RemoteEntry> _folders = const [];
  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _open(_folder);
  }

  Future<void> _open(String folder) async {
    if (_isLoading) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final folders = await widget.foldersIn(folder);
      if (!mounted) return;
      setState(() {
        _folder = folder;
        // A folder can't be moved into itself.
        _folders = [
          for (final item in folders)
            if (item.path != widget.entry.path) item,
        ];
      });
    } on SshException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSame = _folder == remoteParent(widget.entry.path);
    final isAllowed = widget.canMoveInto(_folder);
    final hint = _error ??
        (isAllowed ? widget.note : 'Nothing can be moved into this folder.');
    return AlertDialog(
      title: Text('Move "${widget.entry.name}"'),
      content: SizedBox(
        width: 440,
        height: 360,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_upward_rounded, size: 20),
                  tooltip: 'Up',
                  onPressed: _folder == '/' || _isLoading
                      ? null
                      : () => _open(remoteParent(_folder)),
                ),
                Expanded(
                  child: Text(_folder,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ),
              ],
            ),
            SizedBox(
              height: 3,
              child: _isLoading ? const LinearProgressIndicator() : null,
            ),
            Expanded(
              child: Material(
                type: MaterialType.transparency,
                child: _folders.isEmpty && !_isLoading
                    ? const Center(child: Text('No folders in here.'))
                    : ListView(
                        children: [
                          for (final item in _folders)
                            ListTile(
                              dense: true,
                              leading: const Icon(Icons.folder_rounded,
                                  color: filesFolder),
                              title: Text(item.name),
                              trailing: const Icon(Icons.chevron_right_rounded),
                              onTap: () => _open(item.path),
                            ),
                        ],
                      ),
              ),
            ),
            if (hint != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(hint,
                    style: _error == null
                        ? null
                        : const TextStyle(color: filesRed)),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: isSame || !isAllowed || _isLoading
              ? null
              : () => Navigator.pop(context, _folder),
          child: const Text('Move here'),
        ),
      ],
    );
  }
}
