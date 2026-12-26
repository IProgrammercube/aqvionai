import 'dart:convert';
import 'dart:typed_data';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/files/model/cron_job.dart';
import 'package:aqvionai/features/files/model/file_details.dart';

/// Files, disk space and cron jobs of one connected server. Methods throw an
/// [SshException] with a message for the user if they fail.
class ServerFiles {
  ServerFiles._(this._connection, this._files, this.home, this._userId);

  static Future<ServerFiles> open(SshConnection connection) async {
    final files = await connection.openFiles();
    final userId = await connection.run('id -u');
    return ServerFiles._(connection, files, await files.home(),
        int.tryParse(userId.output.trim()));
  }

  /// Larger files can only be downloaded, not opened.
  static const maxTextBytes = 1024 * 1024;

  /// Deleting these would break the server.
  static const _systemFolders = {
    '/bin', '/boot', '/dev', '/etc', '/home', '/lib', '/lib64', '/opt', //
    '/proc', '/root', '/run', '/sbin', '/srv', '/sys', '/usr', '/var',
  };

  /// Everything in these belongs to Linux and must stay where it is.
  static const _linuxFolders = {
    'bin', 'boot', 'dev', 'etc', 'lib', 'lib32', 'lib64', 'libx32', //
    'proc', 'run', 'sbin', 'snap', 'sys', 'usr', 'var',
  };

  /// For work that depends on the amount of data.
  static const _longTimeout = Duration(minutes: 30);

  final SshConnection _connection;
  final RemoteFiles _files;

  /// The signed-in user's home folder.
  final String home;

  /// Null if unknown, which allows no renaming or moving.
  final int? _userId;

  /// Folders first, then by name.
  Future<List<RemoteEntry>> list(String folder) async {
    final entries = await _files.list(folder);
    return entries
      ..sort((a, b) => a.isFolder != b.isFolder
          ? (a.isFolder ? -1 : 1)
          : a.name.toLowerCase().compareTo(b.name.toLowerCase()));
  }

  Future<DiskSpace> diskSpace(String folder) async {
    final result = await _connection.run('df -Pk ${shellQuote(folder)}');
    final numbers = RegExp(r'\s(\d+)\s+(\d+)\s+(\d+)\s+\d+%')
        .firstMatch(result.output.trim().split('\n').last);
    if (numbers == null) {
      throw const SshException('The disk space could not be read.');
    }
    int bytes(int group) => int.parse(numbers[group]!) * 1024;
    return (total: bytes(1), used: bytes(2), available: bytes(3));
  }

  /// Adds up the folders' contents, which can take long, so it is limited to
  /// 20 seconds and runs at low priority. Folders it did not get to are left
  /// out of the result.
  Future<Map<String, FolderSize>> folderSizes(List<String> folders) async {
    if (folders.isEmpty) return const {};
    final result = await _connection.run(
        r'$(command -v timeout >/dev/null && echo timeout 20) nice -n 19 '
        'du -skx ${folders.map(shellQuote).join(' ')}');
    return {
      for (final line in result.output.split('\n'))
        if (line.split('\t') case [final size, final path])
          if (int.tryParse(size) case final kilobytes?)
            path: (
              bytes: kilobytes * 1024,
              isPartial: result.errors.contains(path),
            ),
    };
  }

  Future<RemoteEntry> info(String path) => _files.info(path);

  /// The text of a file, or an [SshException] if it can't be edited as text.
  Future<String> readText(String path) async {
    final bytes = await _files.readStart(path, maxTextBytes + 1);
    if (bytes.length > maxTextBytes) {
      throw const SshException(
          'This file is too large to open here. Download it instead.');
    }
    try {
      if (!bytes.contains(0)) return utf8.decode(bytes);
    } on FormatException {
      // Not text; explained below.
    }
    throw const SshException(
        'This is not a text file, so it can\'t be shown. Download it instead.');
  }

  Future<void> writeText(String path, String text) =>
      _files.overwrite(path, utf8.encode(text));

  Future<void> createFolder(String path) => _files.createFolder(path);

  Future<void> createFile(String path,
          {String text = '', bool executable = false}) =>
      _files.create(path, Stream.value(utf8.encode(text)),
          executable: executable);

  Future<void> upload(String path, Stream<List<int>> data,
          {bool replace = false}) =>
      _files.create(path, data, replace: replace);

  Stream<Uint8List> read(String path) => _files.read(path);

  /// Why [path] must not be deleted, or null if it may be.
  String? whyProtected(String path) => _systemFolders.contains(path)
      ? 'This is a system folder. Deleting it would break the server.'
      : home == path || home.startsWith('$path/')
          ? 'This folder holds your home folder and login key. Deleting it '
              'would lock you out of the server.'
          : null;

  bool _belongsToLinux(String path) {
    if (path == '/') return true;
    // Settings and login keys, such as .bashrc and .ssh.
    if (path.startsWith(remotePath(home, '.'))) return true;
    if (path == '/var/www' || path.startsWith('/var/www/')) return false;
    return _linuxFolders.contains(path.split('/')[1]);
  }

  /// Whether the user may rename and move [entry]: only what they created
  /// themselves, never what Linux needs.
  bool canMove(RemoteEntry entry) =>
      _userId != null &&
      entry.ownerId == _userId &&
      remoteParent(entry.path) != '/' &&
      !_belongsToLinux(entry.path) &&
      whyProtected(entry.path) == null;

  /// Whether something may be moved into [folder].
  bool canMoveInto(String folder) => !_belongsToLinux(folder);

  Future<void> rename(RemoteEntry entry, String name) =>
      _moveOwn(entry, remotePath(remoteParent(entry.path), name));

  Future<void> moveInto(RemoteEntry entry, String folder) async {
    if (!canMoveInto(folder)) {
      throw const SshException('Nothing can be moved into a system folder.');
    }
    if (folder == entry.path || folder.startsWith('${entry.path}/')) {
      throw const SshException('A folder can\'t be moved into itself.');
    }
    await _moveOwn(entry, remotePath(folder, entry.name));
  }

  Future<void> _moveOwn(RemoteEntry entry, String target) async {
    if (!canMove(entry)) {
      throw const SshException(
          'Only files and folders you created can be renamed or moved.');
    }
    await _move(entry.path, target);
  }

  /// Never replaces anything. Also works between disks.
  Future<void> _move(String path, String target) async {
    final to = shellQuote(target);
    final result = await _connection.run(
        'if [ -e $to ] || [ -L $to ]; then exit 17; fi; '
        'mv -- ${shellQuote(path)} $to',
        timeout: _longTimeout);
    if (result.exitCode == 0) return;
    throw SshException(result.exitCode == 17
        ? 'Something with this name already exists there.'
        : result.errors.contains('ermission denied')
            ? 'Permission denied. This user is not allowed to do that here.'
            : 'This could not be moved. ${_firstLine(result.errors)}');
  }

  static final _archive = RegExp(r'\.(zip|tar\.gz|tgz)$', caseSensitive: false);

  static bool isArchive(String name) => _archive.hasMatch(name);

  /// Unpacks an archive into a new folder inside [folder], so nothing existing
  /// is replaced. Returns the new folder's name. [name] is the archive's own
  /// name.
  Future<String> extract(String archive,
      {required String folder, required String name}) async {
    final work = remotePath(
        folder, '.extracting-${DateTime.now().millisecondsSinceEpoch}');
    await _files.createFolder(work);
    try {
      await _unpack(archive, work, isZip: name.toLowerCase().endsWith('.zip'));
      // Macs add this folder to the zip files they make.
      await _connection.run('rm -rf -- ${shellQuote('$work/__MACOSX')}');
      final contents = await _files.list(work);
      if (contents.isEmpty) {
        throw const SshException('There is nothing in this file.');
      }
      // Most archives hold one folder, which needs no other around it.
      final only = contents.length == 1 && contents.single.isFolder
          ? contents.single
          : null;
      final wanted = only?.name ?? name.replaceFirst(_archive, '');
      final taken = {for (final entry in await _files.list(folder)) entry.name};
      var free = wanted;
      for (var i = 2; taken.contains(free); i++) {
        free = '$wanted-$i';
      }
      await _move(only?.path ?? work, remotePath(folder, free));
      return free;
    } finally {
      // Gone already if it became the new folder.
      await _connection
          .run('rm -rf -- ${shellQuote(work)}')
          .then<void>((_) {}, onError: (_) {});
    }
  }

  Future<void> _unpack(String archive, String target,
      {required bool isZip}) async {
    final (from, to) = (shellQuote(archive), shellQuote(target));
    final result = await _connection.run(
        isZip
            // unzip ends with 1 if there were only warnings.
            ? 'if command -v unzip >/dev/null; then '
                'unzip -q -o $from -d $to; [ \$? -le 1 ]; '
                'elif command -v python3 >/dev/null; then '
                'python3 -I -m zipfile -e $from $to; '
                'else exit 127; fi'
            : 'tar -xzof $from -C $to',
        timeout: _longTimeout);
    if (result.exitCode == 0) return;
    if (result.exitCode == 127) {
      throw const SshException('This server can\'t extract zip files. Install '
          '"unzip" in the terminal, then try again.');
    }
    throw SshException(result.errors.contains('password')
        ? 'This zip file is protected with a password, so it can\'t be '
            'extracted here.'
        : 'This file could not be extracted. It may be damaged, or the disk '
            'may be full.');
  }

  /// Deletes a file, or a folder with everything in it. A link is deleted
  /// without touching what it points to.
  Future<void> delete(String path) async {
    if (whyProtected(path) case final reason?) throw SshException(reason);
    final result = await _connection.run('rm -rf -- ${shellQuote(path)}');
    if (result.exitCode != 0) {
      throw SshException(result.errors.contains('ermission denied')
          ? 'Permission denied. Not everything could be deleted.'
          : 'Not everything could be deleted. ${_firstLine(result.errors)}');
    }
  }

  /// Packs a folder while it is being downloaded, without using space on the
  /// server. Makes a .zip if the server can, otherwise a .tar.gz.
  Future<({String fileName, SshProcess process})> packFolder(
      String path) async {
    final name = path.substring(path.lastIndexOf('/') + 1);
    final parent = shellQuote(remoteParent(path));
    final folder = shellQuote('./$name');
    final hasZip =
        (await _connection.run('command -v zip')).exitCode == 0;
    return hasZip
        ? (
            fileName: '$name.zip',
            process: await _connection.start('cd $parent && zip -qry - $folder'),
          )
        : (
            fileName: '$name.tar.gz',
            process: await _connection.start('cd $parent && tar -czf - $folder'),
          );
  }

  Future<List<CronJob>> cronJobs() async => [
        for (final line in (await _readCrontab()).split('\n'))
          ?CronJob.parse(line),
      ];

  Future<void> addCronJob(String schedule, String command) async {
    final current = await _readCrontab();
    final separator = current.isEmpty || current.endsWith('\n') ? '' : '\n';
    await _writeCrontab('$current$separator$schedule $command\n');
  }

  /// Deletes the job, or replaces it with [schedule] and [command].
  Future<void> changeCronJob(CronJob job,
      {String? schedule, String? command}) async {
    final lines = (await _readCrontab()).split('\n');
    final index = lines.indexOf(job.line);
    if (index < 0) {
      throw const SshException(
          'This job was changed on the server meanwhile. Try again.');
    }
    if (schedule == null) {
      lines.removeAt(index);
    } else {
      lines[index] = '$schedule $command';
    }
    await _writeCrontab(lines.join('\n'));
  }

  /// Only an answer that is certainly the user's crontab is returned, as it is
  /// written back after a change.
  Future<String> _readCrontab() async {
    final result = await _connection.run('crontab -l');
    if (result.exitCode == 0) return result.output;
    if (result.errors.contains('no crontab for')) return '';
    if (result.exitCode == 127) {
      throw const SshException('Cron is not installed on this server.');
    }
    throw SshException(
        'The cron jobs could not be read. ${_firstLine(result.errors)}');
  }

  Future<void> _writeCrontab(String text) async {
    final result = await _connection.run('crontab -', input: text);
    if (result.exitCode != 0) {
      throw SshException(
          'The server did not accept this. ${_firstLine(result.errors)}');
    }
  }

  static String _firstLine(String text) => text.trim().split('\n').first;
}
