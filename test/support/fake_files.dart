import 'dart:convert';
import 'dart:typed_data';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/files/data/local_files.dart';

/// A server's files in memory: folders are null, files have contents.
class FakeFiles implements RemoteFiles {
  final Map<String, String?> items = {
    '/': null,
    '/etc': null,
    '/home': null,
    '/home/ubuntu': null,
    '/home/ubuntu/app': null,
    '/home/ubuntu/app/logs': null,
    '/home/ubuntu/notes.txt': 'hello',
    '/home/ubuntu/deploy.sh': 'echo hi',
  };
  final Set<String> executables = {};

  /// Everything else belongs to the signed-in user.
  final Set<String> ownedByRoot = {'/etc', '/home'};

  /// What zip files contain.
  Map<String, String?> zipContents = {'site': null, 'site/index.html': 'hi'};
  bool hasUnzip = true;

  /// Null when cron is not installed.
  String? crontab = '# my jobs\nMAILTO=me\n0 2 * * * /opt/backup.sh\n';
  final List<String> commands = [];

  /// Folders that this user may not open.
  final Set<String> denied = {};
  DateTime modified = DateTime(2025, 3, 4);

  static const _missing =
      SshException('This file or folder no longer exists.');

  RemoteEntry _entry(String path) => RemoteEntry(
        path: path,
        kind: items[path] == null
            ? RemoteEntryKind.folder
            : RemoteEntryKind.file,
        size: utf8.encode(items[path] ?? '').length,
        modified: modified,
        ownerId: ownedByRoot.contains(path) ? 0 : 1000,
      );

  @override
  Future<String> home() async => '/home/ubuntu';

  @override
  Future<List<RemoteEntry>> list(String folder) async {
    if (denied.contains(folder)) throw const SshException('Permission denied.');
    if (!items.containsKey(folder)) throw _missing;
    return [
      for (final path in items.keys)
        if (path != '/' && remoteParent(path) == folder) _entry(path),
    ];
  }

  @override
  Future<RemoteEntry> info(String path) async =>
      items.containsKey(path) ? _entry(path) : throw _missing;

  @override
  Future<Uint8List> readStart(String path, int limit) async {
    final bytes = utf8.encode(items[path]!);
    return bytes.sublist(0, bytes.length.clamp(0, limit));
  }

  @override
  Stream<Uint8List> read(String path) =>
      Stream.value(utf8.encode(items[path]!));

  @override
  Future<void> createFolder(String path) async => items[path] = null;

  @override
  Future<void> create(String path, Stream<List<int>> data,
      {bool executable = false, bool replace = false}) async {
    if (items.containsKey(path) && !replace) {
      throw const SshException('Something with this name already exists.');
    }
    items[path] = await utf8.decodeStream(data);
    if (executable) executables.add(path);
  }

  @override
  Future<void> overwrite(String path, Uint8List data) async =>
      items[path] = utf8.decode(data);

  SshResult run(String command, String input) {
    commands.add(command);
    SshResult answer(int exitCode, [String output = '', String errors = '']) =>
        (exitCode: exitCode, output: output, errors: errors);
    if (command == 'id -u') return answer(0, '1000\n');
    if (RegExp(r"mv -- '(.*)' '(.*)'$").firstMatch(command) case final mv?) {
      final (from, to) = (mv[1]!, mv[2]!);
      if (items.containsKey(to)) return answer(17);
      for (final path in items.keys.toList()) {
        if (path == from || path.startsWith('$from/')) {
          items[to + path.substring(from.length)] = items.remove(path);
        }
      }
      return answer(0);
    }
    if (RegExp("unzip -q -o '(.*)' -d '(.*?)'").firstMatch(command)
        case final unzip?) {
      if (!hasUnzip) return answer(127);
      if (!items.containsKey(unzip[1])) return answer(9);
      zipContents.forEach((path, text) => items['${unzip[2]}/$path'] = text);
      return answer(0);
    }
    if (command.startsWith('df ')) {
      return answer(0,
          'Filesystem 1024-blocks Used Available Capacity Mounted on\n/dev/a 104857600 65011712 39845888 62% /\n');
    }
    if (command.contains(' du ')) {
      return answer(1, '1258291\t/home/ubuntu/app\n');
    }
    if (command.startsWith('rm -rf -- ')) {
      final path = command.substring(11, command.length - 1);
      items.removeWhere((p, _) => p == path || p.startsWith('$path/'));
      return answer(0);
    }
    if (command == 'command -v zip') return answer(0, '/usr/bin/zip');
    if (command.startsWith('crontab') && crontab == null) {
      return answer(127, '', 'crontab: command not found');
    }
    if (command == 'crontab -l') return answer(0, crontab!);
    if (command == 'crontab -') {
      crontab = input;
      return answer(0);
    }
    return answer(127, '', 'unknown: $command');
  }
}

class FakeProcess implements SshProcess {
  FakeProcess(this._exitCode);

  final int? _exitCode;

  @override
  Stream<Uint8List> get output => Stream.value(utf8.encode('packed'));

  @override
  Future<SshResult> get result async =>
      (exitCode: _exitCode, output: '', errors: '');

  @override
  void stop() {}
}

/// The user's own device.
class FakeLocalFiles implements LocalFiles {
  final Map<String, String> saved = {};
  LocalFile? chosen;

  @override
  Future<bool> save(String fileName, Stream<List<int>> data) async {
    saved[fileName] = await utf8.decodeStream(data);
    return true;
  }

  @override
  Future<LocalFile?> choose({bool onlyZip = false}) async => chosen;
}
