import 'dart:typed_data';

enum RemoteEntryKind { folder, file, other }

/// A file or folder on a server.
class RemoteEntry {
  const RemoteEntry({
    required this.path,
    required this.kind,
    this.isLink = false,
    this.size = 0,
    this.modified,
    this.ownerId,
  });

  /// Absolute, without a slash at the end.
  final String path;

  /// What a link points to, for a link.
  final RemoteEntryKind kind;
  final bool isLink;
  final int size;
  final DateTime? modified;

  /// Number of the user who owns it.
  final int? ownerId;

  String get name => path.substring(path.lastIndexOf('/') + 1);
  bool get isFolder => kind == RemoteEntryKind.folder;
  bool get isFile => kind == RemoteEntryKind.file;
}

/// Path of [name] inside [folder].
String remotePath(String folder, String name) =>
    folder == '/' ? '/$name' : '$folder/$name';

String remoteParent(String path) {
  final slash = path.lastIndexOf('/');
  return slash <= 0 ? '/' : path.substring(0, slash);
}

/// Files on a server. Every method throws an SshException with a message for
/// the user if it fails.
abstract interface class RemoteFiles {
  /// The signed-in user's home folder.
  Future<String> home();

  Future<List<RemoteEntry>> list(String folder);

  Future<RemoteEntry> info(String path);

  /// At most [limit] bytes from the start of the file.
  Future<Uint8List> readStart(String path, int limit);

  Stream<Uint8List> read(String path);

  /// Fails if something with this name already exists.
  Future<void> createFolder(String path);

  /// Creates a file from [data]. Fails if something with this name already
  /// exists, unless [replace] is true.
  Future<void> create(
    String path,
    Stream<List<int>> data, {
    bool executable = false,
    bool replace = false,
  });

  /// Replaces the contents of an existing file, keeping its owner and
  /// permissions.
  Future<void> overwrite(String path, Uint8List data);
}
