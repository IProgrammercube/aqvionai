import 'package:aqvionai/features/installer/model/server_package.dart';

/// Why nothing can be built on a server.
enum BuildIssue { rights, dockerMissing, dockerStopped, gitMissing }

/// Where the code is. An empty [branch] means the repository's main one, and an
/// empty [folder] the top of the repository.
typedef CodeSource = ({String address, String branch, String folder});

/// The list of files ends here, so that it stays quick.
const mostFiles = 3000;

/// The code as it was when it was checked.
typedef CheckedCode = ({
  CodeSource source,
  String commit,
  String branch,
  List<ServerCheck> findings,

  /// Paths below the folder of [source], at most [mostFiles].
  List<String> files,

  /// The one in the repository. Null if there is none.
  String? dockerfile,

  /// What the app suggests. Empty if it does not know the kind of program.
  String suggestion,

  /// Where the program listens. Null if that is not clear.
  int? port,
});

/// An image to build and push.
typedef BuildOrder = ({
  CodeSource source,
  String commit,
  String branch,

  /// Null to use the one in the repository.
  String? dockerfile,
  String image,
  String version,
  int port,

  /// Whether the image must answer before it is pushed.
  bool isTested,
});

/// A container on the server that this app started from the same image.
typedef DeployedImage = ({
  String name,
  String version,
  int port,

  /// Whether other computers can reach the port.
  bool isPublic,
  bool isWorking,
});

/// Title of the step that starts the image once.
const testStep = 'Test the image';

/// What the user follows while something is built.
typedef BuildPlan = ({
  String name,
  String image,
  String version,
  int port,
  List<String> steps,
});

/// The address without what a browser adds to it.
String cleanAddress(String value) => value
    .trim()
    .replaceFirst(RegExp(r'[?#].*$'), '')
    .replaceFirst(RegExp(r'(/-)?/(tree|blob|src)/.*$'), '')
    .replaceFirst(RegExp(r'/+$'), '');

String? addressProblem(String value) =>
    RegExp(r'^https://[A-Za-z0-9.-]+(:\d+)?(/[A-Za-z0-9._~-]+){2,}$')
            .hasMatch(cleanAddress(value))
        ? null
        : 'Enter an address such as https://github.com/my-company/shop.git';

/// Such as `github.com`.
String hostOf(String address) =>
    Uri.tryParse(address.trim())?.authority.toLowerCase() ?? '';

/// GitHub's own page for adding the file [name], or for changing it if it
/// [exists]. The user is signed in there with the browser. Null for other
/// servers.
String? gitHubFilePage(CodeSource source, String branch, String name,
    {bool exists = false}) {
  final address = cleanAddress(source.address);
  if (hostOf(address) != 'github.com') return null;
  final folder = source.folder.replaceFirst(RegExp(r'/+$'), '');
  return Uri.parse(address)
      .replace(
        path: [
          Uri.parse(address).path.replaceFirst(RegExp(r'\.git$'), ''),
          exists ? 'edit' : 'new',
          branch,
          if (folder.isNotEmpty) folder,
          if (exists) name,
        ].join('/'),
        queryParameters: exists ? null : {'filename': name},
      )
      .toString();
}

/// Such as `shop`, in the form that images and containers need.
String repositoryName(String address) {
  final name = cleanAddress(address)
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.git$'), '')
      .toLowerCase()
      .replaceAll(RegExp('[^a-z0-9._-]+'), '-')
      .replaceAll(RegExp(r'^[._-]+|[._-]+$'), '');
  return name.isEmpty ? 'app' : name;
}

String? branchProblem(String value) =>
    value.isEmpty ||
            RegExp(r'^[A-Za-z0-9_][A-Za-z0-9_./+#@-]*$').hasMatch(value) &&
                !value.contains('..')
        ? null
        : 'Enter a branch, such as main';

String? folderProblem(String value) =>
    value.isEmpty ||
            RegExp(r'^[A-Za-z0-9_][A-Za-z0-9 _.-]*(/[A-Za-z0-9_][A-Za-z0-9 _.-]*)*/?$')
                .hasMatch(value)
        ? null
        : 'Enter a folder in the repository, such as backend';

String? dockerfileProblem(String value) =>
    RegExp(r'^\s*FROM\s+\S', multiLine: true, caseSensitive: false)
            .hasMatch(value)
        ? null
        : 'A Dockerfile needs a line that starts with FROM';

/// The port that a Dockerfile names, or null.
int? exposedPort(String dockerfile) => int.tryParse(
    RegExp(r'^\s*EXPOSE\s+(\d+)', multiLine: true, caseSensitive: false)
            .allMatches(dockerfile)
            .lastOrNull
            ?.group(1) ??
        '');
