/// A login that Jenkins gets as a credential.
class JenkinsLogin {
  const JenkinsLogin({
    required this.id,
    required this.label,
    required this.username,
    required this.secret,
  });

  /// Name of the credential, for use in jobs.
  final String id;
  final String label;
  final String username;
  final String secret;
}

/// What Jenkins gets on a server. It holds passwords and tokens, so keep it in
/// memory only and never log it.
class JenkinsSetup {
  const JenkinsSetup({
    required this.host,
    this.user,
    this.logins = const [],
    this.variables = const {},
    this.repository,
  });

  /// Address of the server.
  final String host;

  /// Null leaves users and port as they are.
  final JenkinsUser? user;
  final List<JenkinsLogin> logins;

  /// Values that all jobs can use, such as the address of a registry.
  final Map<String, String> variables;

  /// For a first job that fetches the code. `login` is the [JenkinsLogin.id]
  /// that it uses.
  final ({String address, String branch, String login})? repository;
}

class JenkinsUser {
  const JenkinsUser({
    required this.name,
    required this.email,
    required this.port,
    required this.password,
    required this.replacesPassword,
  });

  final String name;
  final String email;
  final int port;
  final String password;

  /// Whether a user of that name who is already there gets [password] too.
  final bool replacesPassword;
}
