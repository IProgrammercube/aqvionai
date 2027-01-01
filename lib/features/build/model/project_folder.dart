/// A folder of a repository, with what is in it.
class ProjectFolder {
  ProjectFolder._(this.name, this.path);

  /// Sorts [files], which are paths such as `src/main.dart`, into folders.
  factory ProjectFolder.of(String name, Iterable<String> files) {
    final top = ProjectFolder._(name, '');
    for (final file in files) {
      final parts = file.split('/');
      var folder = top;
      for (final part in parts.take(parts.length - 1)) {
        final parent = folder;
        folder = parent._folders.putIfAbsent(
            part, () => ProjectFolder._(part, parent.pathOf(part)));
      }
      folder._files.add(parts.last);
    }
    return top;
  }

  final String name;

  /// Empty for the top folder.
  final String path;
  final Map<String, ProjectFolder> _folders = {};
  final List<String> _files = [];

  late final List<ProjectFolder> folders = _folders.values.toList()
    ..sort((a, b) => _compare(a.name, b.name));
  late final List<String> files = [..._files]..sort(_compare);

  String pathOf(String child) => path.isEmpty ? child : '$path/$child';

  /// The folder at [path] below this one, or null.
  ProjectFolder? find(String path) {
    ProjectFolder? folder = this;
    if (path.isEmpty) return folder;
    for (final part in path.split('/')) {
      folder = folder?._folders[part];
    }
    return folder;
  }

  static int _compare(String a, String b) {
    final order = a.toLowerCase().compareTo(b.toLowerCase());
    return order == 0 ? a.compareTo(b) : order;
  }
}
