import 'package:freezed_annotation/freezed_annotation.dart';

part 'connection.freezed.dart';
part 'connection.g.dart';

/// One field of a connection's form.
class ConnectionField {
  const ConnectionField(
    this.key,
    this.label, {
    this.hint,
    this.initial = '',
    this.options,
    this.check,
  });

  /// The backend's name of the field.
  final String key;
  final String label;
  final String? hint;
  final String initial;

  /// Chosen from a list instead of typed: what is shown for each value.
  final Map<String, String>? options;

  /// Returns what is wrong with a value that is not empty, or null.
  final String? Function(String value)? check;
}

const createPassword = "CREATE";
const ownPassword = "OWN";

/// What Jenkins works with. A password or token is never among the [fields].
@JsonEnum(fieldRename: FieldRename.screamingSnake)
enum ConnectionKind {
  git(
    "Git",
    "For getting the source code",
    "Login for the source code, and the repository for a first job",
    secret: "Access token",
    fields: [
      ConnectionField("provider", "Provider",
          initial: "GitHub",
          options: {
            "GitHub": "GitHub",
            "GitLab": "GitLab",
            "Bitbucket": "Bitbucket",
            "Other": "Other",
          }),
      ConnectionField("address", "Repository address",
          hint: "https://github.com/my-company/shop.git", check: _webAddress),
      ConnectionField("username", "Username", check: _noSpaces),
      ConnectionField("branch", "Branch", initial: "main", check: _noSpaces),
    ],
  ),
  jfrog(
    "JFrog",
    "For storing build results",
    "Login and server for storing build results",
    secret: "Access token",
    fields: [
      ConnectionField("address", "JFrog address",
          hint: "https://my-company.jfrog.io", check: _webAddress),
      ConnectionField("username", "Username", check: _noSpaces),
      ConnectionField("repository", "Repository",
          hint: "libs-release-local", check: _noSpaces),
    ],
  ),
  docker(
    "Docker registry",
    "Docker Hub or your own registry",
    "Login for pushing images",
    secret: "Password or access token",
    fields: [
      ConnectionField("address", "Registry address",
          initial: "docker.io", check: _address),
      ConnectionField("username", "Username", check: _noSpaces),
      ConnectionField("namespace", "Namespace", hint: "my-company", check: _noSpaces),
    ],
  ),
  quay(
    "Quay",
    "Container images at Quay",
    "Login for pushing images",
    secret: "Robot token",
    fields: [
      ConnectionField("address", "Quay address", initial: "quay.io", check: _address),
      ConnectionField("organisation", "Organisation or username",
          hint: "my-company", check: _noSpaces),
      ConnectionField("robot", "Robot account",
          hint: "my-company+jenkins", check: _robot),
    ],
  ),
  jenkins(
    "Jenkins user",
    "The login you want for Jenkins",
    "Its admin user, email and port",
    secret: "Password",
    fields: [
      ConnectionField("username", "Desired username",
          initial: "jenkins-admin", check: _noSpaces),
      ConnectionField("email", "Email", check: _email),
      ConnectionField("port", "Port", initial: "8080", check: _port),
      ConnectionField("password", "Password choice",
          initial: createPassword, options: {
            createPassword: "Create a strong one for me",
            ownPassword: "I choose my own",
          }),
    ],
  );

  const ConnectionKind(this.label, this.description, this.forJenkins,
      {required this.secret, required this.fields});

  final String label;
  final String description;

  /// What Jenkins gets from it.
  final String forJenkins;

  /// Label of the password or token.
  final String secret;
  final List<ConnectionField> fields;
}

String? _noSpaces(String value) =>
    value.contains(RegExp(r'\s')) ? "Must not contain spaces" : null;

/// A login inside an address would be shown on the screen.
String? _address(String value) {
  if (_noSpaces(value) case final problem?) return problem;
  return value.contains('@') ? "Leave the login out of the address" : null;
}

String? _webAddress(String value) {
  final uri = Uri.tryParse(value);
  return uri == null || !uri.isScheme('https') || uri.host.isEmpty
      ? "Enter an address that starts with https://"
      : _address(value);
}

String? _robot(String value) => RegExp(r'^[^\s+]+\+[^\s+]+$').hasMatch(value)
    ? null
    : "Enter it as organisation+name";

String? _email(String value) => RegExp(r'^[^\s@]+@[^\s@]+$').hasMatch(value)
    ? null
    : "Enter a valid email address";

String? _port(String value) {
  final port = int.tryParse(value);
  return port == null || port < 1 || port > 65535
      ? "Enter a number from 1 to 65535"
      : null;
}

/// A connection as the backend returns it: without its password or token.
@freezed
abstract class SavedConnection with _$SavedConnection {
  const factory SavedConnection({
    required int id,
    required ConnectionKind kind,

    /// Tells apart the logins of one kind.
    required String name,
    required Map<String, String> details,

    /// Whether a password or token is stored.
    required bool hasSecret,
  }) = _SavedConnection;

  const SavedConnection._();

  factory SavedConnection.fromJson(Map<String, dynamic> json) =>
      _$SavedConnectionFromJson(json);

  String get username =>
      details[kind == ConnectionKind.quay ? 'robot' : 'username'] ?? '';

  /// What it is for, in one line.
  String get summary => switch (kind) {
        ConnectionKind.git => '${details['address']}, ${details['branch']}',
        ConnectionKind.jenkins => details['email'] ?? '',
        _ => '$username, ${details['address']}',
      };

  /// The registry that it signs in to, such as `quay.io`. Null if it is not
  /// for a registry.
  String? get registry => switch (kind) {
        ConnectionKind.quay ||
        ConnectionKind.docker =>
          _registryHost(details['address'] ?? ''),
        _ => null,
      };

  /// The organisation or user whose images it is for.
  String get namespace =>
      details[kind == ConnectionKind.quay ? 'organisation' : 'namespace'] ?? '';
}

String _registryHost(String address) {
  final host = address
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp('^https?://'), '')
      .split('/')
      .first;
  return const {'hub.docker.com', 'index.docker.io', 'registry-1.docker.io'}
          .contains(host)
      ? 'docker.io'
      : host;
}

/// What came out of trying a login. [message] can be shown to the user.
@freezed
abstract class ConnectionTest with _$ConnectionTest {
  const factory ConnectionTest({required bool ok, required String message}) =
      _ConnectionTest;

  factory ConnectionTest.fromJson(Map<String, dynamic> json) =>
      _$ConnectionTestFromJson(json);
}
