import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

typedef LocalFile = ({String name, int size, Stream<List<int>> Function() read});

/// Files on the user's own device.
class LocalFiles {
  const LocalFiles();

  /// Phones only accept a file that is completely in memory.
  static const _maxPhoneBytes = 200 * 1024 * 1024;

  /// Asks where to save, then saves [data] there. Returns false if the user
  /// cancels, without listening to [data]. An incomplete file is deleted.
  Future<bool> save(String fileName, Stream<List<int>> data) async {
    if (defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS) {
      final bytes = BytesBuilder(copy: false);
      await for (final chunk in data) {
        bytes.add(chunk);
        if (bytes.length > _maxPhoneBytes) {
          throw const FileSystemException(
              'Phones can only download up to 200 MB.');
        }
      }
      return await FilePicker.saveFile(
              fileName: fileName, bytes: bytes.takeBytes()) !=
          null;
    }

    // Creates an empty file, which is then filled as the data arrives.
    final uri =
        await FilePicker.saveFile(fileName: fileName, bytes: Uint8List(0));
    if (uri == null) return false;
    final file = File.fromUri(uri);
    final sink = file.openWrite();
    try {
      await sink.addStream(data);
      await sink.close();
      return true;
    } catch (_) {
      await sink.close().catchError((_) {});
      await file.delete().catchError((_) => file);
      rethrow;
    }
  }

  /// Lets the user choose a file, only with this [extension] if given. Returns
  /// null if they cancel.
  Future<LocalFile?> choose({String? extension}) async {
    final path = (await FilePicker.pickFile(
      type: extension == null ? FileType.any : FileType.custom,
      allowedExtensions: extension == null ? null : [extension],
    ))
        ?.path;
    if (path == null) return null;
    final file = File(path);
    return (
      name: path.split(Platform.pathSeparator).last,
      size: await file.length(),
      read: file.openRead,
    );
  }
}

final localFilesProvider = Provider<LocalFiles>((ref) => const LocalFiles());
