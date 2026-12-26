/// Space on the disk that holds a folder, in bytes.
typedef DiskSpace = ({int used, int available, int total});

/// Size of everything in a folder, in bytes. [isPartial] when some of it could
/// not be read.
typedef FolderSize = ({int bytes, bool isPartial});
