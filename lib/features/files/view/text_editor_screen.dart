import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/files/view/file_dialogs.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/files/view_model/file_manager_view_model.dart';

/// Shows a text file and lets the user change it.
class TextEditorScreen extends ConsumerStatefulWidget {
  const TextEditorScreen({
    super.key,
    required this.tabId,
    required this.file,
    required this.text,
  });

  final int tabId;
  final RemoteEntry file;
  final String text;

  @override
  ConsumerState<TextEditorScreen> createState() => _TextEditorScreenState();
}

class _TextEditorScreenState extends ConsumerState<TextEditorScreen> {
  late final _text = TextEditingController(text: widget.text);
  late String _savedText = widget.text;

  /// The file as it was when last read or saved here.
  late RemoteEntry _file = widget.file;
  bool _isSaving = false;

  bool get _isChanged => _text.text != _savedText;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<bool> _confirm(String title, String details, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => Theme(
          data: filesTheme,
          child: DeleteDialog(title: title, details: details, action: action),
        ),
      ) ??
      false;

  Future<void> _save() async {
    final viewModel =
        ref.read(fileManagerViewModelProvider(widget.tabId).notifier);
    final text = _text.text;
    setState(() => _isSaving = true);
    try {
      final now = await viewModel.fileInfo(_file.path);
      if (!mounted) return;
      final isSame =
          now.size == _file.size && now.modified == _file.modified;
      if (!isSame &&
          !await _confirm(
              'Overwrite newer changes?',
              'This file was changed on the server after you opened it. '
                  'Saving replaces those changes.',
              'Overwrite')) {
        return;
      }
      await viewModel.writeText(_file.path, text);
      final saved = await viewModel.fileInfo(_file.path);
      if (!mounted) return;
      setState(() {
        _file = saved;
        _savedText = text;
      });
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Saved')));
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keeps the connection's state alive while this screen is open.
    ref.watch(fileManagerViewModelProvider(widget.tabId).select((s) => s.status));
    return ListenableBuilder(
      listenable: _text,
      builder: (context, _) => PopScope(
        canPop: !_isChanged,
        onPopInvokedWithResult: (didPop, _) async {
          if (didPop) return;
          if (await _confirm('Discard your changes?',
                  'What you changed in ${_file.name} is not saved.', 'Discard') &&
              context.mounted) {
            setState(() => _savedText = _text.text);
            WidgetsBinding.instance
                .addPostFrameCallback((_) => Navigator.pop(this.context));
          }
        },
        child: Theme(
          data: filesTheme,
          child: Scaffold(
            appBar: AppBar(
              title: Text('${_file.name}${_isChanged ? ' (not saved)' : ''}'),
              actions: [
                FilledButton(
                  onPressed: _isChanged && !_isSaving ? _save : null,
                  child: Text(_isSaving ? 'Saving...' : 'Save'),
                ),
                const SizedBox(width: 12),
              ],
            ),
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 10,
                  children: [
                    Text(_file.path,
                        style: TextStyle(
                            color: filesTheme.colorScheme.onSurfaceVariant)),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        expands: true,
                        maxLines: null,
                        textAlignVertical: TextAlignVertical.top,
                        autocorrect: false,
                        enableSuggestions: false,
                        smartDashesType: SmartDashesType.disabled,
                        smartQuotesType: SmartQuotesType.disabled,
                        style: filesMono,
                        decoration: const InputDecoration(
                            hintText: 'This file is empty.'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
