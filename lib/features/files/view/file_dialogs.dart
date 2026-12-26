import 'package:flutter/material.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';

enum NewItem { folder, file, script }

/// Asks for the name of a new item. Returns null if the user cancels.
class NewItemDialog extends StatefulWidget {
  const NewItemDialog(
      {super.key, required this.kind, required this.takenNames})
      : currentName = null,
        note = null;

  /// Asks for another name for an existing item.
  const NewItemDialog.rename({
    super.key,
    required String this.currentName,
    required this.takenNames,
    this.note,
  }) : kind = null;

  /// Null when renaming.
  final NewItem? kind;
  final String? currentName;

  /// Something the user should know before renaming.
  final String? note;
  final Set<String> takenNames;

  @override
  State<NewItemDialog> createState() => _NewItemDialogState();
}

class _NewItemDialogState extends State<NewItemDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.currentName);

  @override
  void initState() {
    super.initState();
    // Selects the name without its ending, which usually stays.
    final name = _name.text;
    final dot = name.lastIndexOf('.');
    _name.selection = TextSelection(
        baseOffset: 0, extentOffset: dot > 0 ? dot : name.length);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String get _fullName {
    final name = _name.text.trim();
    return widget.kind == NewItem.script &&
            name.isNotEmpty &&
            !name.contains('.')
        ? '$name.sh'
        : name;
  }

  String? _validate(String? _) {
    final name = _fullName;
    if (name.isEmpty) return 'Required';
    if (name == '.' || name == '..' || name.contains('/')) {
      return 'A name can\'t be "." or "..", or contain "/"';
    }
    if (name == widget.currentName) return 'Enter a different name';
    if (widget.takenNames.contains(name)) return '"$name" already exists';
    return null;
  }

  void _create() {
    if (_form.currentState!.validate()) Navigator.pop(context, _fullName);
  }

  @override
  Widget build(BuildContext context) {
    final (title, hint) = switch (widget.kind) {
      NewItem.folder => ('New folder', 'reports'),
      NewItem.file => ('New file', 'notes.txt'),
      NewItem.script => ('New script', 'backup.sh'),
      null => ('Rename', ''),
    };
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 380,
        child: Form(
          key: _form,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                TextFormField(
                  controller: _name,
                  autofocus: true,
                  autocorrect: false,
                  decoration:
                      InputDecoration(labelText: 'Name', hintText: hint),
                  validator: _validate,
                  onFieldSubmitted: (_) => _create(),
                ),
                if (widget.note case final note?) Text(note),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _create,
          child: Text(widget.kind == null ? 'Rename' : 'Create'),
        ),
      ],
    );
  }
}

/// Returns true if the user confirms.
class DeleteDialog extends StatelessWidget {
  const DeleteDialog({
    super.key,
    required this.title,
    required this.details,
    this.action = 'Delete',
  });

  final String title;
  final String details;
  final String action;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(details),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: filesRed),
          onPressed: () => Navigator.pop(context, true),
          child: Text(action),
        ),
      ],
    );
  }
}
