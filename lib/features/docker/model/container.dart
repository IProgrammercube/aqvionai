/// Those that need attention come first.
enum ContainerState {
  restarting('Restarting'),
  unhealthy('Unhealthy'),
  failed('Failed'),
  stopped('Stopped'),
  paused('Paused'),
  running('Running');

  const ContainerState(this.label);

  final String label;

  bool get isWorking => this == running;

  /// Whether someone has stopped or paused it, so nothing is wrong.
  bool get isAtRest => this == stopped || this == paused;

  bool get canBeDeleted => this == stopped || this == failed;

  /// Whether its program runs, however well.
  bool get isActive => this == running || this == unhealthy || this == restarting;
}

/// What the user chose when this app started a container, so that it can be
/// started again with another version.
typedef Publishing = ({
  /// Port on the server.
  int port,

  /// Port on which the program in the container listens.
  int containerPort,

  /// Whether other computers can reach the port.
  bool isPublic,

  /// Folder in the container whose files are kept. Null for none.
  String? dataFolder,
});

typedef DockerContainer = ({
  String id,
  String name,

  /// Without the version, such as `quay.io/company/shop`.
  String image,
  String version,
  ContainerState state,

  /// Why it does not work, in plain words.
  String? problem,

  /// The last thing it wrote, if it does not work. It often says why.
  String? lastLine,

  /// Since it was started, or since it ended.
  Duration? age,

  /// Those on the server, such as `8081` or `53/udp`.
  List<String> ports,

  /// Such as `1.2%` and `180MiB`. Null while it does not run.
  String? cpu,
  String? memory,

  /// Null if it was not started by this app.
  Publishing? publishing,

  /// Whose login this app used to download its image. Null for none.
  String? registryUser,
});

enum ContainerAction { start, stop, restart, remove }

/// A container to start. [settings] are `NAME=value` lines, which can hold
/// passwords, so never log them.
class Deployment {
  const Deployment({
    required this.name,
    required this.image,
    required this.version,
    required this.publishing,
    this.settings = const [],
    this.isUpdate = false,
  });

  final String name;
  final String image;
  final String version;
  final Publishing publishing;
  final List<String> settings;

  /// Replaces the container of that name, with the settings it has.
  final bool isUpdate;
}

/// What the user follows while something is deployed.
typedef DeployPlan = ({String name, bool isUpdate, List<String> steps});

/// Why the containers can't be shown.
enum DockerIssue { missing, stopped, denied }

/// The server that keeps [image], such as `quay.io`.
String registryOf(String image) {
  final slash = image.indexOf('/');
  if (slash < 0) return dockerHub;
  final host = image.substring(0, slash);
  return host.contains('.') || host.contains(':') || host == 'localhost'
      ? host
      : dockerHub;
}

const dockerHub = 'docker.io';

/// The organisation or user that [image] belongs to. Empty for `nginx`.
String namespaceOf(String image) {
  final parts = image.split('/');
  if (registryOf(image) == parts.first) parts.removeAt(0);
  return parts.length < 2 ? '' : parts.first;
}

String? containerNameProblem(String value) =>
    RegExp(r'^[A-Za-z0-9][A-Za-z0-9_.-]{1,62}$').hasMatch(value)
        ? null
        : 'Use letters, digits, dots, - and _';

/// The image that is meant by an address copied from the browser, such as
/// `https://quay.io/repository/company/shop`. Others stay as they are.
String cleanImage(String value) => value
    .trim()
    .replaceFirst(RegExp(r'^https?://'), '')
    .replaceFirst(RegExp(r'[?#].*$'), '')
    .replaceFirst(RegExp(r'/+$'), '')
    .replaceFirst(RegExp(r'^quay\.io/repository/'), 'quay.io/')
    .replaceFirst(RegExp(r'^hub\.docker\.com/(r|_)/'), '');

String? imageProblem(String text) {
  final value = cleanImage(text);
  // A colon is only right in front of the port of a registry.
  if (value.split('/').last.contains(RegExp('[:@]'))) {
    return 'Enter the version in its own field';
  }
  return RegExp(r'^[A-Za-z0-9][A-Za-z0-9.-]*(:\d+)?(/[a-z0-9][a-z0-9._-]*)*$')
              .hasMatch(value) &&
          (value.contains('/') || value == value.toLowerCase())
      ? null
      : 'Enter an image, such as nginx or quay.io/company/shop';
}

String? versionProblem(String value) =>
    RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_.-]{0,127}$').hasMatch(value)
        ? null
        : 'Enter a version, such as 1.0 or latest';

String? portProblem(String value) {
  final port = RegExp(r'^\d{1,5}$').hasMatch(value) ? int.parse(value) : 0;
  return port < 1 || port > 65535 ? 'Enter a port from 1 to 65535' : null;
}

/// An empty folder means that nothing is kept.
String? dataFolderProblem(String value) =>
    value.isEmpty || RegExp(r'^(/[A-Za-z0-9._-]*[A-Za-z0-9_-])+$').hasMatch(value)
        ? null
        : 'Enter a full path, such as /var/lib/mysql';

/// The filled lines of what the user typed.
List<String> settingLines(String text) => [
      for (final line in text.split(RegExp(r'\r?\n')))
        if (line.trim().isNotEmpty) line.trim(),
    ];

String? settingsProblem(String text) {
  for (final line in settingLines(text)) {
    if (!RegExp(r'^[A-Za-z_][A-Za-z0-9_]*=').hasMatch(line)) {
      // Not the line itself, as it can hold a password.
      return 'Write each line as NAME=value';
    }
  }
  return null;
}
