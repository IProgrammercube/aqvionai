/// Something that can be cleaned without losing anything the user made.
enum CleanupKind {
  packageCache(
    'Downloaded package files',
    'Left over from installations and updates. Downloaded again when needed.',
  ),
  oldLogs(
    'Old system logs',
    'Keeps the latest 100 MB. Older entries can\'t be read afterwards.',
  ),
  crashReports(
    'Crash reports',
    'Saved when programs crashed. Only needed to look into those crashes.',
  ),
  dockerBuildCache(
    'Docker build cache',
    'The next build of an image takes longer. Images and containers stay.',
  );

  const CleanupKind(this.label, this.description);

  final String label;
  final String description;
}

/// What can be freed, and the largest folders of the main disk.
typedef SpaceReport = ({
  Map<CleanupKind, int> cleanable,
  List<({String path, int bytes})> largest,
});

/// A disk that files can be stored on.
typedef ServerDisk = ({
  /// Where it appears in the server's folders, such as `/` or `/data`.
  String mount,
  String type,
  int totalBytes,
  int freeBytes,

  /// Whether the cloud provider empties it when the server is stopped.
  bool isTemporary,
});

/// A new folder on one of the server's disks.
typedef ServerLocation = ({String mount, String name});

extension ServerLocationPath on ServerLocation {
  /// Extra software of the main disk belongs in `/opt`.
  String get path => mount == '/' ? '/opt/$name' : '$mount/$name';
}

final _folderName = RegExp(r'^[A-Za-z0-9][A-Za-z0-9._-]{0,63}$');

/// Why [name] can't be used for a new folder. Null if it can.
String? folderNameProblem(String name) => name.isEmpty
    ? 'Enter a folder name.'
    : _folderName.hasMatch(name)
        ? null
        : 'Use only letters, digits, dots, dashes and underscores.';
