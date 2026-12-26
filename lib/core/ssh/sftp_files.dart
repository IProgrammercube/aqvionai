import 'dart:async';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';

import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';

/// [RemoteFiles] over SFTP.
class SftpFiles implements RemoteFiles {
  SftpFiles(this._client, this._closed) {
    // Only matters while something is waiting for an answer.
    _lost.ignore();
  }

  /// Sent at once when uploading, so that distant servers aren't slow.
  static const _uploadBlock = 1024 * 1024;

  static const _connectionLost =
      SshException('The connection to the server was lost.');

  final SftpClient _client;

  /// Completes when the connection ends. dartssh2 leaves requests without an
  /// answer waiting for ever, so they are ended here.
  final Future<void> _closed;
  late final Future<Never> _lost =
      _closed.then<Never>((_) => throw _connectionLost);

  @override
  Future<String> home() => _guard(() => _client.absolute('.'));

  @override
  Future<List<RemoteEntry>> list(String folder) => _guard(() async {
        final names = await _client.listdir(folder);
        return Future.wait([
          for (final item in names)
            if (item.filename != '.' && item.filename != '..')
              _entry(remotePath(folder, item.filename), item.attr),
        ]);
      });

  @override
  Future<RemoteEntry> info(String path) => _guard(() async =>
      _entry(path, await _client.stat(path, followLink: false)));

  Future<RemoteEntry> _entry(String path, SftpFileAttrs attrs) async {
    final isLink = attrs.isSymbolicLink;
    var target = attrs;
    if (isLink) {
      try {
        target = await _client.stat(path);
      } on SftpError {
        // The link leads nowhere, so it is shown as neither file nor folder.
      }
    }
    final modified = target.modifyTime;
    return RemoteEntry(
      path: path,
      kind: target.isDirectory
          ? RemoteEntryKind.folder
          : target.isFile
              ? RemoteEntryKind.file
              : RemoteEntryKind.other,
      isLink: isLink,
      size: target.size ?? 0,
      modified: modified == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(modified * 1000),
      ownerId: attrs.userID,
    );
  }

  @override
  Future<Uint8List> readStart(String path, int limit) => _guard(() async {
        final file = await _client.open(path);
        try {
          return await file.readBytes(length: limit);
        } finally {
          await file.close();
        }
      });

  @override
  Stream<Uint8List> read(String path) async* {
    final file = await _guard(() => _client.open(path));
    final chunks = StreamIterator(file.read());
    var isLost = false;
    _closed.whenComplete(() {
      isLost = true;
      chunks.cancel(); // Ends the loop below.
    }).ignore();
    try {
      while (await chunks.moveNext()) {
        yield chunks.current;
      }
      if (isLost) throw _connectionLost;
    } catch (e) {
      throw _explain(e);
    } finally {
      chunks.cancel().ignore();
      file.close().ignore();
    }
  }

  @override
  Future<void> createFolder(String path) =>
      _guard(() => _client.mkdir(path), newPath: path);

  @override
  Future<void> create(
    String path,
    Stream<List<int>> data, {
    bool executable = false,
    bool replace = false,
  }) =>
      _guard(() async {
        final file = await _client.open(
          path,
          mode: SftpFileOpenMode.write |
              SftpFileOpenMode.create |
              (replace
                  ? SftpFileOpenMode.truncate
                  : SftpFileOpenMode.exclusive),
        );
        try {
          if (executable) {
            await file.setStat(
                SftpFileAttrs(mode: const SftpFileMode.value(0x1ED))); // 755
          }
          final block = BytesBuilder(copy: false);
          var offset = 0;
          Future<void> send() async {
            final bytes = block.takeBytes();
            await file.writeBytes(bytes, offset: offset);
            offset += bytes.length;
          }

          await for (final chunk in data) {
            block.add(chunk);
            if (block.length >= _uploadBlock) await send();
          }
          if (block.isNotEmpty) await send();
        } finally {
          await file.close();
        }
      }, newPath: replace ? null : path);

  @override
  Future<void> overwrite(String path, Uint8List data) => _guard(() async {
        final file = await _client.open(path,
            mode: SftpFileOpenMode.write | SftpFileOpenMode.truncate);
        try {
          await file.writeBytes(data);
        } finally {
          await file.close();
        }
      });

  /// [newPath] is set when the action must create it: servers report a name
  /// that is taken only as a general failure.
  Future<T> _guard<T>(Future<T> Function() action, {String? newPath}) async {
    try {
      return await Future.any([action(), _lost]);
    } catch (e) {
      if (newPath != null &&
          e is SftpStatusError &&
          e.code == SftpStatusCode.failure &&
          await _exists(newPath)) {
        throw const SshException('Something with this name already exists.');
      }
      throw _explain(e);
    }
  }

  Future<bool> _exists(String path) async {
    try {
      await _client.stat(path, followLink: false);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Object _explain(Object error) => switch (error) {
        SftpStatusError(code: SftpStatusCode.permissionDenied) =>
          const SshException(
              'Permission denied. This user is not allowed to do that here.'),
        SftpStatusError(code: SftpStatusCode.noSuchFile) =>
          const SshException('This file or folder no longer exists.'),
        SftpStatusError(:final message) => SshException(
            'The server could not do this${message.isEmpty ? '' : ' ($message)'}. '
            'The disk may be full.'),
        SftpError() || SSHError() || StateError() => _connectionLost,
        _ => error,
      };
}
