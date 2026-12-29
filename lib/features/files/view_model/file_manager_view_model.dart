import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/storage/local_files.dart';
import 'package:aqvionai/features/files/data/server_files.dart';
import 'package:aqvionai/features/files/model/cron_job.dart';
import 'package:aqvionai/features/files/model/file_details.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_connector.dart';

part 'file_manager_view_model.freezed.dart';

/// [total] is null when it can't be known in advance.
typedef Transfer = ({
  TransferKind kind,
  String name,
  int done,
  int? total,
});

enum TransferKind { download, upload, extract }

@freezed
abstract class FileManagerState with _$FileManagerState {
  const factory FileManagerState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,
    ConnectionNotice? notice,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,

    /// Whether the user must choose a key file before connecting.
    @Default(false) bool needsKey,

    /// The user and host connected to. Empty before the first connection.
    @Default('') String login,
    @Default('/') String folder,
    @Default(<RemoteEntry>[]) List<RemoteEntry> entries,
    @Default(false) bool isLoading,

    /// Names of the folders inside each folder seen so far.
    @Default(<String, List<String>>{}) Map<String, List<String>> tree,

    /// Sizes of the folders in [entries], as far as known.
    @Default(<String, FolderSize>{}) Map<String, FolderSize> sizes,
    DiskSpace? disk,

    /// Null while loading or when [cronProblem] is set.
    List<CronJob>? cronJobs,
    String? cronProblem,
    Transfer? transfer,
  }) = _FileManagerState;
}

/// Files of one server. The actions throw an [SshException] with a message for
/// the user if they fail.
class FileManagerViewModel extends Notifier<FileManagerState> {
  FileManagerViewModel(this.tabId);

  final int tabId;

  late SavedServer _server;
  SshConnection? _connection;
  ServerFiles? _files;
  SshKeyFile? _key;

  /// Counts folder changes, to ignore answers for a folder already left.
  int _visit = 0;
  bool _cancelTransfer = false;

  @override
  FileManagerState build() {
    ref.onDispose(() => _connection?.close());
    return const FileManagerState();
  }

  Future<void> start(SavedServer server) async {
    _server = server;
    if (server.sshKeyName == null) {
      state = state.copyWith(needsKey: true);
    } else {
      await connect();
    }
  }

  Future<void> pickKeyFile() async {
    final service = ref.read(sshServiceProvider);
    final path = await service.pickKeyFile();
    if (path == null || !ref.mounted) return;
    try {
      _key = await service.readKeyFile(path);
    } on FormatException catch (e) {
      return _connectFailed(e.message);
    }
    if (!ref.mounted) return;
    state = state.copyWith(needsKey: false);
    await connect();
  }

  /// Pass [trustedFingerprint] once the user has accepted a changed identity.
  Future<void> connect({String? trustedFingerprint}) async {
    if (state.status != ConnectionStatus.disconnected) return;
    state = state.copyWith(
      status: ConnectionStatus.connecting,
      notice: null,
      changedFingerprint: null,
    );
    SshConnection? connection;
    try {
      connection = await connectToServer(ref, _server,
          key: _key, trustedFingerprint: trustedFingerprint);
      final files = await ServerFiles.open(connection);
      if (!ref.mounted) return connection.close();
      await _connected(connection, files);
    } on HostIdentityChanged catch (e) {
      _connectFailed(e.message);
      if (ref.mounted) {
        state = state.copyWith(changedFingerprint: e.fingerprint);
      }
    } on SshException catch (e) {
      connection?.close();
      _connectFailed(e.message);
    }
  }

  Future<void> _connected(SshConnection connection, ServerFiles files) async {
    _connection = connection;
    _files = files;
    unawaited(connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _files = null;
      state = state.copyWith(
        status: ConnectionStatus.disconnected,
        isLoading: false,
        notice: (text: 'Disconnected from ${state.login}.', isError: false),
      );
    }));
    final isReconnect = state.login.isNotEmpty;
    state = state.copyWith(
      status: ConnectionStatus.connected,
      login: '${_server.username}@${_server.host}',
    );
    unawaited(loadCronJobs());
    try {
      await openFolder(isReconnect ? state.folder : files.home);
    } on SshException {
      if (ref.mounted && _files == files) await openFolder('/');
    }
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  ServerFiles get _connectedFiles =>
      _files ?? (throw const SshException('Not connected to the server.'));

  /// Stays in the current folder if [folder] can't be opened.
  Future<void> openFolder(String folder) async {
    final files = _connectedFiles;
    final visit = ++_visit;
    bool isCurrent() => ref.mounted && visit == _visit;
    state = state.copyWith(isLoading: true);
    final List<RemoteEntry> entries;
    try {
      entries = await files.list(folder);
    } finally {
      if (isCurrent()) state = state.copyWith(isLoading: false);
    }
    if (!isCurrent()) return;
    state = state.copyWith(
      folder: folder,
      entries: entries,
      sizes: folder == state.folder ? state.sizes : const {},
      tree: {...state.tree, folder: _folderNames(entries)},
    );
    unawaited(_loadTree(files, folder));
    unawaited(_loadDisk(files, folder, isCurrent));
    unawaited(_loadSizes(files, folder, entries, isCurrent));
  }

  Future<void> refresh() => openFolder(state.folder);

  static List<String> _folderNames(List<RemoteEntry> entries) => [
        for (final entry in entries)
          if (entry.isFolder) entry.name,
      ];

  /// Loads the folders above [folder], so the tree shows the way to it.
  Future<void> _loadTree(ServerFiles files, String folder) async {
    for (var path = folder; path != '/';) {
      path = remoteParent(path);
      if (state.tree.containsKey(path)) continue;
      try {
        final names = _folderNames(await files.list(path));
        if (!ref.mounted) return;
        state = state.copyWith(tree: {...state.tree, path: names});
      } on SshException {
        if (!ref.mounted) return;
      }
    }
  }

  Future<void> _loadDisk(
      ServerFiles files, String folder, bool Function() isCurrent) async {
    DiskSpace? disk;
    try {
      disk = await files.diskSpace(folder);
    } on SshException {
      // Shown as unknown.
    }
    if (isCurrent()) state = state.copyWith(disk: disk);
  }

  Future<void> _loadSizes(ServerFiles files, String folder,
      List<RemoteEntry> entries, bool Function() isCurrent) async {
    // Reading the whole disk would take long and slow the server down.
    if (folder == '/') return;
    try {
      final sizes = await files.folderSizes([
        for (final entry in entries)
          if (entry.isFolder && !entry.isLink) entry.path,
      ]);
      if (isCurrent()) state = state.copyWith(sizes: sizes);
    } on SshException {
      // Shown as unknown.
    }
  }

  Future<void> createFolder(String name) async {
    await _connectedFiles.createFolder(remotePath(state.folder, name));
    await _refreshIfOpen();
  }

  /// Returns the new file.
  Future<RemoteEntry> createFile(String name, {bool isScript = false}) async {
    final files = _connectedFiles;
    final path = remotePath(state.folder, name);
    await files.createFile(path,
        text: isScript ? '#!/bin/bash\n\n' : '', executable: isScript);
    final entry = await files.info(path);
    await _refreshIfOpen();
    return entry;
  }

  /// Why [entry] must not be deleted, or null if it may be.
  String? whyProtected(RemoteEntry entry) =>
      _files?.whyProtected(entry.path);

  Future<void> delete(RemoteEntry entry) async {
    try {
      await _connectedFiles.delete(entry.path);
    } finally {
      await _refreshIfOpen();
    }
  }

  bool isArchive(String name) => ServerFiles.isArchive(name);

  /// Whether [entry] was created by the user, so it can be renamed and moved.
  bool canMove(RemoteEntry entry) => _files?.canMove(entry) ?? false;

  bool canMoveInto(String folder) => _files?.canMoveInto(folder) ?? false;

  Future<void> rename(RemoteEntry entry, String name) async {
    try {
      await _connectedFiles.rename(entry, name);
      _forget({entry.path});
    } finally {
      await _refreshIfOpen();
    }
  }

  Future<void> moveInto(RemoteEntry entry, String folder) async {
    try {
      await _connectedFiles.moveInto(entry, folder);
      _forget({entry.path, folder});
    } finally {
      await _refreshIfOpen();
    }
  }

  /// Removes folders that have changed from the tree. Those on the way to the
  /// open folder are then loaded again.
  void _forget(Set<String> folders) {
    if (!ref.mounted) return;
    state = state.copyWith(tree: {
      for (final MapEntry(:key, :value) in state.tree.entries)
        if (!folders.any((path) => key == path || key.startsWith('$path/')))
          key: value,
    });
  }

  /// The folders inside [folder].
  Future<List<RemoteEntry>> foldersIn(String folder) async => [
        for (final entry in await _connectedFiles.list(folder))
          if (entry.isFolder) entry,
      ];

  /// Unpacks an archive next to it. Returns the new folder's name.
  Future<String> extract(RemoteEntry entry) async {
    final files = _connectedFiles;
    if (state.transfer != null) throw _busy;
    _startTransfer(TransferKind.extract, entry.name);
    try {
      return await files.extract(entry.path,
          folder: remoteParent(entry.path), name: entry.name);
    } finally {
      _endTransfer();
      await _refreshIfOpen();
    }
  }

  /// Uploads a zip file and unpacks it in the current folder, without keeping
  /// the zip file there. Returns the new folder's name, or null if the user
  /// cancelled.
  Future<String?> uploadAndExtract(LocalFile file) async {
    final files = _connectedFiles;
    final folder = state.folder;
    final zip = '.upload-${DateTime.now().millisecondsSinceEpoch}.zip';
    final path = remotePath(folder, zip);
    if (!await _send(files, file, path)) return null;
    if (!ref.mounted) return null;
    _startTransfer(TransferKind.extract, file.name);
    try {
      return await files.extract(path, folder: folder, name: file.name);
    } finally {
      await files.delete(path).catchError((_) {});
      _endTransfer();
      await _refreshIfOpen();
    }
  }

  Future<void> _refreshIfOpen() async {
    if (ref.mounted && _files != null) await refresh();
  }

  Future<String> readText(RemoteEntry entry) =>
      _connectedFiles.readText(entry.path);

  /// The file as it is now, to notice changes made by others.
  Future<RemoteEntry> fileInfo(String path) => _connectedFiles.info(path);

  Future<void> writeText(String path, String text) async {
    await _connectedFiles.writeText(path, text);
    await _refreshIfOpen();
  }

  /// Downloads a file, or a folder as one packed file. Returns a message for
  /// the user, or null if they cancelled.
  Future<String?> download(RemoteEntry entry) async {
    final files = _connectedFiles;
    if (state.transfer != null) throw _busy;
    SshProcess? process;
    var isIncomplete = false;
    var fileName = entry.name;
    Stream<List<int>> data;
    // Set at once, so that a second download can't start meanwhile.
    _startTransfer(TransferKind.download, fileName);
    try {
      if (entry.isFolder) {
        final pack = await files.packFolder(entry.path);
        process = pack.process;
        fileName = pack.fileName;
        data = () async* {
          yield* pack.process.output;
          final result = await pack.process.result;
          if (result.exitCode == null) throw _interrupted;
          isIncomplete = result.exitCode != 0;
        }();
      } else {
        data = () async* {
          var received = 0;
          await for (final chunk in files.read(entry.path)) {
            received += chunk.length;
            yield chunk;
          }
          if (received < entry.size) throw _interrupted;
        }();
      }
      if (!ref.mounted) return null;
      _startTransfer(TransferKind.download, fileName,
          total: entry.isFolder ? null : entry.size);
      final saved =
          await ref.read(localFilesProvider).save(fileName, _counted(data));
      if (!saved) return null;
      return isIncomplete
          ? '$fileName was saved, but some files are missing from it because '
              'this user may not read them.'
          : '$fileName was saved.';
    } on _Cancelled {
      return null;
    } on FileSystemException catch (e) {
      throw SshException('The file could not be saved. ${e.message}');
    } finally {
      process?.stop();
      _endTransfer();
    }
  }

  Future<LocalFile?> chooseUpload({bool onlyZip = false}) =>
      ref.read(localFilesProvider).choose(extension: onlyZip ? 'zip' : null);

  /// Uploads into the current folder. Returns false if the user cancelled.
  Future<bool> upload(LocalFile file, {bool replace = false}) async {
    try {
      return await _send(
          _connectedFiles, file, remotePath(state.folder, file.name),
          replace: replace);
    } finally {
      await _refreshIfOpen();
    }
  }

  Future<bool> _send(ServerFiles files, LocalFile file, String path,
      {bool replace = false}) async {
    if (state.transfer != null) throw _busy;
    _startTransfer(TransferKind.upload, file.name, total: file.size);
    var started = false;
    try {
      await files.upload(path, _counted(file.read(), onData: () {
        started = true;
      }), replace: replace);
      return true;
    } catch (e) {
      // Nothing of a refused upload has reached the server.
      if (started && !replace) {
        await files.delete(path).catchError((_) {});
      }
      if (e is _Cancelled) return false;
      if (e is FileSystemException) {
        throw SshException('The file could not be read. ${e.message}');
      }
      rethrow;
    } finally {
      _endTransfer();
    }
  }

  void cancelTransfer() => _cancelTransfer = true;

  static const _busy =
      SshException('Wait until the current transfer has finished.');
  static const _interrupted = SshException(
      'The connection was lost, so the download was not completed.');

  void _startTransfer(TransferKind kind, String name, {int? total}) {
    _cancelTransfer = false;
    state = state.copyWith(
        transfer: (kind: kind, name: name, done: 0, total: total));
  }

  void _endTransfer() {
    if (ref.mounted) state = state.copyWith(transfer: null);
  }

  /// Passes [data] on, showing the progress a few times per second.
  Stream<List<int>> _counted(Stream<List<int>> data,
      {void Function()? onData}) async* {
    var done = 0;
    final sinceUpdate = Stopwatch()..start();
    await for (final chunk in data) {
      if (_cancelTransfer || !ref.mounted) throw const _Cancelled();
      onData?.call();
      yield chunk;
      done += chunk.length;
      final transfer = state.transfer;
      if (transfer != null && sinceUpdate.elapsedMilliseconds > 200) {
        sinceUpdate.reset();
        state = state.copyWith(transfer: (
          kind: transfer.kind,
          name: transfer.name,
          done: done,
          total: transfer.total,
        ));
      }
    }
  }

  Future<void> loadCronJobs() async {
    final files = _files;
    if (files == null) return;
    List<CronJob>? jobs;
    String? problem;
    try {
      jobs = await files.cronJobs();
    } on SshException catch (e) {
      problem = e.message;
    }
    if (ref.mounted) {
      state = state.copyWith(cronJobs: jobs, cronProblem: problem);
    }
  }

  /// Adds a job, or changes [job] if given.
  Future<void> saveCronJob(String schedule, String command,
      {CronJob? job}) async {
    final files = _connectedFiles;
    try {
      job == null
          ? await files.addCronJob(schedule, command)
          : await files.changeCronJob(job,
              schedule: schedule, command: command);
    } finally {
      await loadCronJobs();
    }
  }

  Future<void> deleteCronJob(CronJob job) async {
    try {
      await _connectedFiles.changeCronJob(job);
    } finally {
      await loadCronJobs();
    }
  }
}

class _Cancelled implements Exception {
  const _Cancelled();
}

/// One file manager per tab, each with its own connection. Closing the tab
/// discards its view model, which closes the connection.
final fileManagerViewModelProvider = NotifierProvider.autoDispose
    .family<FileManagerViewModel, FileManagerState, int>(
        FileManagerViewModel.new);
