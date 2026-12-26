import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/files/model/cron_job.dart';
import 'package:aqvionai/features/files/view/cron_section.dart';
import 'package:aqvionai/features/files/view/file_dialogs.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/files/view/folder_tree.dart';
import 'package:aqvionai/features/files/view/move_dialog.dart';
import 'package:aqvionai/features/files/view/text_editor_screen.dart';
import 'package:aqvionai/features/files/view_model/file_manager_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';

/// The files of one server.
class FileManagerTab extends ConsumerStatefulWidget {
  const FileManagerTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<FileManagerTab> createState() => _FileManagerTabState();
}

class _FileManagerTabState extends ConsumerState<FileManagerTab> {
  late final _provider = fileManagerViewModelProvider(widget.tabId);
  final _scroll = ScrollController();

  FileManagerViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _run(() => _viewModel.start(widget.server));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  /// Runs an action and shows why it failed. Returns whether it succeeded.
  Future<bool> _run(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
      return false;
    }
  }

  void _showMessage(String text) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(text)));

  Future<void> _openFolder(String path) async {
    if (await _run(() => _viewModel.openFolder(path)) &&
        mounted &&
        _scroll.hasClients) {
      _scroll.jumpTo(0);
    }
  }

  Future<T?> _dialog<T>(Widget dialog) => showDialog<T>(
        context: context,
        builder: (_) => Theme(data: filesTheme, child: dialog),
      );

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    final trusted = await _dialog<bool>(ChangedIdentityDialog(
        host: widget.server.host, fingerprint: fingerprint));
    if (trusted == true && mounted) {
      await _run(() => _viewModel.connect(trustedFingerprint: fingerprint));
    }
  }

  Future<void> _view(RemoteEntry entry) async {
    if (entry.isFolder) return _openFolder(entry.path);
    await _run(() async {
      final text = await _viewModel.readText(entry);
      final info = await _viewModel.fileInfo(entry.path);
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) =>
              TextEditorScreen(tabId: widget.tabId, file: info, text: text),
        ),
      );
    });
  }

  Future<void> _create(NewItem kind) async {
    final names = {
      for (final entry in ref.read(_provider).entries) entry.name,
    };
    final name =
        await _dialog<String>(NewItemDialog(kind: kind, takenNames: names));
    if (name == null || !mounted) return;
    if (kind == NewItem.folder) {
      await _run(() => _viewModel.createFolder(name));
      return;
    }
    RemoteEntry? file;
    await _run(() async => file = await _viewModel.createFile(name,
        isScript: kind == NewItem.script));
    if (file case final file? when mounted) await _view(file);
  }

  Future<void> _delete(RemoteEntry entry) async {
    if (_viewModel.whyProtected(entry) case final reason?) {
      return showErrorMessage(context, reason);
    }
    final confirmed = await _dialog<bool>(DeleteDialog(
      title: entry.isLink
          ? 'Delete this link?'
          : entry.isFolder
              ? 'Delete this folder?'
              : 'Delete this file?',
      details: '${entry.path}\n\n${entry.isLink ? 'Only the link is deleted, not what it points to.' : entry.isFolder ? 'Everything inside it is deleted too. This can\'t be undone.' : 'This can\'t be undone.'}',
    ));
    if (confirmed == true && mounted) {
      await _run(() => _viewModel.delete(entry));
    }
  }

  /// A cron job keeps using the old path, so the user should know.
  String? _cronNote(RemoteEntry entry) {
    final isUsed = (ref.read(_provider).cronJobs ?? const <CronJob>[])
        .any((job) => job.command.contains(entry.path));
    return isUsed
        ? 'A cron job uses this path. Change the job afterwards, or it will '
            'stop working.'
        : null;
  }

  Future<void> _rename(RemoteEntry entry) async {
    final name = await _dialog<String>(NewItemDialog.rename(
      currentName: entry.name,
      takenNames: {
        for (final other in ref.read(_provider).entries) other.name,
      },
      note: _cronNote(entry),
    ));
    if (name != null && mounted) {
      await _run(() => _viewModel.rename(entry, name));
    }
  }

  Future<void> _move(RemoteEntry entry) async {
    final folder = await _dialog<String>(MoveDialog(
      entry: entry,
      foldersIn: _viewModel.foldersIn,
      canMoveInto: _viewModel.canMoveInto,
      note: _cronNote(entry),
    ));
    if (folder == null || !mounted) return;
    if (await _run(() => _viewModel.moveInto(entry, folder)) && mounted) {
      _showMessage('${entry.name} was moved to $folder.');
    }
  }

  Future<void> _extract(RemoteEntry entry) => _run(() async {
        final name = await _viewModel.extract(entry);
        if (mounted) _showMessage('Extracted into the folder "$name".');
      });

  Future<void> _uploadZip() => _run(() async {
        final file = await _viewModel.chooseUpload(onlyZip: true);
        if (file == null || !mounted) return;
        if (!file.name.toLowerCase().endsWith('.zip')) {
          throw const SshException('Choose a .zip file.');
        }
        final name = await _viewModel.uploadAndExtract(file);
        if (name != null && mounted) {
          _showMessage('Extracted into the folder "$name".');
        }
      });

  Future<void> _download(RemoteEntry entry) => _run(() async {
        final message = await _viewModel.download(entry);
        if (message != null && mounted) _showMessage(message);
      });

  Future<void> _upload() => _run(() async {
        final file = await _viewModel.chooseUpload();
        if (file == null || !mounted) return;
        final existing = ref
            .read(_provider)
            .entries
            .where((entry) => entry.name == file.name)
            .firstOrNull;
        if (existing != null && !existing.isFile) {
          throw SshException('A folder named "${file.name}" already exists.');
        }
        if (existing != null) {
          final replace = await _dialog<bool>(DeleteDialog(
            title: 'Replace this file?',
            details: '${existing.path}\n\nIts current contents will be lost.',
            action: 'Replace',
          ));
          if (replace != true || !mounted) return;
        }
        if (await _viewModel.upload(file, replace: existing != null) &&
            mounted) {
          _showMessage('${file.name} was uploaded.');
        }
      });

  Future<void> _editCronJob([CronJob? job]) async {
    await _dialog<void>(CronJobDialog(
      job: job,
      onSave: (schedule, command) =>
          _viewModel.saveCronJob(schedule, command, job: job),
    ));
  }

  Future<void> _deleteCronJob(CronJob job) async {
    final confirmed = await _dialog<bool>(DeleteDialog(
      title: 'Delete this cron job?',
      details: '${job.schedule} ${job.command}\n\nThe server will no longer '
          'run it. The script itself is kept.',
    ));
    if (confirmed == true && mounted) {
      await _run(() => _viewModel.deleteCronJob(job));
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.changedFingerprint),
        (_, fingerprint) {
      if (fingerprint != null) _askAboutChangedIdentity(fingerprint);
    });
    if (state.login.isEmpty) return _connecting(state);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1000;
        return Row(
          children: [
            if (isWide)
              FolderTree(
                tree: state.tree,
                folder: state.folder,
                onOpen: _openFolder,
              ),
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 3,
                    child: state.isLoading
                        ? const LinearProgressIndicator(minHeight: 3)
                        : null,
                  ),
                  Expanded(child: _content(state)),
                  if (state.transfer case final transfer?)
                    TransferBar(
                        transfer: transfer,
                        onCancel: _viewModel.cancelTransfer),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _connecting(FileManagerState state) => ServerConnectingView(
        serverName: widget.server.name,
        status: state.status,
        notice: state.notice,
        needsKey: state.needsKey,
        onChooseKey: () => _run(_viewModel.pickKeyFile),
        onConnect: () => _run(_viewModel.connect),
      );

  Widget _content(FileManagerState state) {
    final isConnected = state.status == ConnectionStatus.connected;
    return CustomScrollView(
      controller: _scroll,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 17, 20, 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                if (!isConnected) _offline(state),
                PathBar(folder: state.folder, onOpen: _openFolder),
                _heading(state, isConnected),
                DiskCard(disk: state.disk),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: FileTable(
            entries: state.entries,
            sizes: state.sizes,
            isEnabled: isConnected,
            onView: _view,
            onDownload: _download,
            onDelete: _delete,
            isArchive: _viewModel.isArchive,
            onExtract: _extract,
            canMove: _viewModel.canMove,
            onRename: _rename,
            onMove: _move,
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(20),
          sliver: SliverToBoxAdapter(
            child: CronSection(
              jobs: state.cronJobs,
              problem: state.cronProblem,
              isEnabled: isConnected,
              onOpen: _editCronJob,
              onNew: _editCronJob,
              onDelete: _deleteCronJob,
            ),
          ),
        ),
      ],
    );
  }

  Widget _offline(FileManagerState state) {
    final isConnecting = state.status == ConnectionStatus.connecting;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: state.notice == null
              ? const SizedBox.shrink()
              : ConnectionNoticeBar(notice: state.notice!),
        ),
        FilledButton(
          onPressed: isConnecting ? null : () => _run(_viewModel.connect),
          child: Text(isConnecting ? 'Connecting...' : 'Reconnect'),
        ),
      ],
    );
  }

  Widget _heading(FileManagerState state, bool isConnected) {
    final name = state.folder == '/' ? '/ (root)' : state.folder.split('/').last;
    Widget button(String label, VoidCallback onPressed) => OutlinedButton(
        onPressed: isConnected ? onPressed : null, child: Text(label));
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(name,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
            Text('${widget.server.name} · ${state.login}',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant)),
          ],
        ),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            button('+ New folder', () => _create(NewItem.folder)),
            button('+ New file', () => _create(NewItem.file)),
            button('+ New script', () => _create(NewItem.script)),
            button('Upload', _upload),
            Tooltip(
              message: 'Upload a zip file and extract it in this folder',
              child: button('Upload zip', _uploadZip),
            ),
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: 'Refresh',
              onPressed: isConnected
                  ? () => _run(() async {
                        await _viewModel.refresh();
                        await _viewModel.loadCronJobs();
                      })
                  : null,
            ),
          ],
        ),
      ],
    );
  }
}
