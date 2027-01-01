import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// Several services of one project that run together, called a group in the app.

const fewestServices = 2;
const mostServices = 8;

/// Why no group can be built on a server.
enum StackIssue {
  rights,
  dockerMissing,
  dockerStopped,
  gitMissing,
  composeMissing
}

/// A database that the app can add to a group, as a ready image.
enum StackDatabase {
  mysql('MySQL', 'mysql:8.4', 3306, 'jdbc:mysql', 'mysql', '/var/lib/mysql'),
  mariadb('MariaDB', 'mariadb:11.8', 3306, 'jdbc:mariadb', 'mysql',
      '/var/lib/mysql'),
  postgres('PostgreSQL', 'postgres:17', 5432, 'jdbc:postgresql', 'postgresql',
      '/var/lib/postgresql/data');

  const StackDatabase(this.label, this.image, this.port, this.jdbc, this.scheme,
      this.folder);

  final String label;
  final String image;
  final int port;

  /// How addresses of it start in Java, and elsewhere.
  final String jdbc;
  final String scheme;

  /// Where it keeps its data.
  final String folder;
}

/// Names of the added containers, which no service may have.
const databaseService = 'db';
const redisService = 'redis';

/// A service as the user describes it. With an empty [folder], it is searched
/// by its name.
typedef ServicePlace = ({String name, String folder});

typedef StackSource = ({
  String address,
  String branch,
  List<ServicePlace> services,
});

typedef CheckedService = ({
  String name,
  String folder,
  List<ServerCheck> findings,

  /// The one in the repository. Null if there is none.
  String? dockerfile,

  /// What the app suggests. Empty if it does not know the kind of program.
  String suggestion,
  int? port,
  bool isSpring,

  /// What it seems to need.
  StackDatabase? database,
  String? databaseName,
  bool needsRedis,

  /// Names of settings that it reads, such as `LOGIN_PORT`.
  Set<String> variables,
});

/// The Compose file in the main folder of a repository.
const composeFileName = 'docker-compose.yml';

typedef CheckedStack = ({
  StackSource source,
  String commit,
  String branch,
  List<CheckedService> services,

  /// Where passwords or keys seem to be.
  List<String> secrets,

  /// Whether the repository has a file called [composeFileName].
  bool hasComposeFile,
});

/// A service to build or to run. [settings] are `NAME=value` lines, which can
/// hold passwords, so never log them.
class StackService {
  const StackService({
    required this.name,
    required this.folder,
    required this.image,
    required this.version,
    this.dockerfile,
    this.isBuilt = true,
    this.port,
    this.serverPort,
    this.isSpring = false,
    this.usesDatabase = false,
    this.usesRedis = false,
    this.variables = const {},
    this.settings = const [],
  });

  final String name;
  final String folder;
  final String image;
  final String version;

  /// Null to use the one in the repository.
  final String? dockerfile;

  /// Whether to build this version. Otherwise it is in the registry already.
  final bool isBuilt;

  /// Where it listens inside its container. Null if it doesn't.
  final int? port;

  /// Where the browser finds it. Null to keep it inside the group.
  final int? serverPort;
  final bool isSpring;
  final bool usesDatabase;
  final bool usesRedis;
  final Set<String> variables;
  final List<String> settings;

  StackService _copy({required bool isBuilt, int? port}) => StackService(
        name: name,
        folder: folder,
        image: image,
        version: version,
        dockerfile: dockerfile,
        isBuilt: isBuilt,
        port: port ?? this.port,
        serverPort: serverPort,
        isSpring: isSpring,
        usesDatabase: usesDatabase,
        usesRedis: usesRedis,
        variables: variables,
        settings: settings,
      );

  String get fullImage => '$image:$version';
}

class StackOrder {
  const StackOrder({
    required this.name,
    required this.source,
    required this.commit,
    required this.services,
    this.database,
    this.databaseName = 'app',
    this.databasePassword = '',
    this.isPublic = true,
    this.isTested = true,
    this.isDeployed = true,
  });

  /// Of the group.
  final String name;

  /// Its folder is not used.
  final CodeSource source;
  final String commit;
  final List<StackService> services;
  final StackDatabase? database;
  final String databaseName;

  /// Empty to let the server create one. Never log it.
  final String databasePassword;

  /// Whether other computers can reach the ports.
  final bool isPublic;
  final bool isTested;
  final bool isDeployed;

  bool get hasRedis => services.any((s) => s.usesRedis);
  List<StackService> get built => [
        for (final service in services)
          if (service.isBuilt) service,
      ];

  /// The same group without building what is in the registry already.
  StackOrder without(Set<String> pushed) => _copy(
      isTested: isTested,
      isDeployed: isDeployed,
      (s) => s._copy(isBuilt: s.isBuilt && !pushed.contains(s.name)));

  /// The same group, already built and pushed. [ports] are the real ones inside
  /// the containers, by the name of the service.
  StackOrder toDeploy(Map<String, int> ports) => _copy(
      isTested: false,
      isDeployed: true,
      (s) => s._copy(isBuilt: false, port: ports[s.name]));

  StackOrder _copy(StackService Function(StackService) change,
          {required bool isTested, required bool isDeployed}) =>
      StackOrder(
        name: name,
        source: source,
        commit: commit,
        database: database,
        databaseName: databaseName,
        databasePassword: databasePassword,
        isPublic: isPublic,
        isTested: isTested,
        isDeployed: isDeployed,
        services: [for (final service in services) change(service)],
      );
}

/// What the user follows while a group is built or deployed.
typedef StackPlan = ({
  String name,
  bool isBuilt,
  bool isDeployed,
  List<String> steps,
});

typedef GroupMember = ({
  String service,
  String image,
  String version,
  bool isRunning,

  /// Such as `Up 2 hours (healthy)`.
  String status,

  /// On the server. Null if it has none.
  int? port,

  /// Whether other computers can reach that port.
  bool isPublic,
});

/// Where a browser finds [member] of a server at [host]. Null if nothing
/// outside its group can reach it.
String? addressOf(GroupMember member, String host) => member.port == null
    ? null
    : '${Uri(
        scheme: 'http',
        host: member.isPublic ? host : '127.0.0.1',
        port: member.port,
      )}';

/// A group that this app has started on a server.
typedef StackGroup = ({String name, List<GroupMember> members});

enum GroupAction { start, stop, remove }

String? groupNameProblem(String value) =>
    RegExp(r'^[a-z0-9][a-z0-9_-]{0,40}$').hasMatch(value)
        ? null
        : 'Use small letters, digits, - and _';

String? serviceNameProblem(String value) =>
    !RegExp(r'^[a-z][a-z0-9-]{0,39}$').hasMatch(value) || value.endsWith('-')
        ? 'Use small letters, digits and -, such as login-service'
        : value == databaseService || value == redisService
            ? 'This name is for the database. Choose another one'
            : null;

String? databaseNameProblem(String value) =>
    !RegExp(r'^[a-z][a-z0-9_]{0,39}$').hasMatch(value)
        ? 'Use small letters, digits and _'
        : const {'mysql', 'sys', 'postgres', 'template0', 'template1'}
                .contains(value)
            ? 'The database itself uses this name'
            : null;

/// Empty lets the server create one. It becomes part of addresses, so some
/// characters are not possible.
String? databasePasswordProblem(String value) =>
    value.isEmpty || RegExp(r'^[A-Za-z0-9._-]{8,64}$').hasMatch(value)
        ? null
        : 'At least 8 letters, digits, dots, - and _';
