import 'package:aqvionai/features/build/data/code_analysis.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// Examples of settings that a project offers, besides [filesToRead].
const settingExamples = ['.env.example', '.env.sample'];

final _databases = {
  StackDatabase.mariadb: RegExp('mariadb-java-client|"mariadb"|^mariadb\\b',
      multiLine: true),
  StackDatabase.mysql: RegExp(
      'mysql-connector|"mysql2?"|^(pymysql|mysqlclient|aiomysql)\\b'
      '|go-sql-driver/mysql|MySql\\.',
      multiLine: true,
      caseSensitive: false),
  StackDatabase.postgres: RegExp(
      '<artifactId>postgresql|org\\.postgresql:|"(pg|postgres)"'
      '|^(psycopg|asyncpg)|["\']psycopg|lib/pq|jackc/pgx|Npgsql',
      multiLine: true,
      caseSensitive: false),
};

final _redis = RegExp(
    'starter-data-redis|starter-session-data-redis|jedis|"(redis|ioredis)"'
    '|^redis\\b|redis/go-redis|StackExchange\\.Redis',
    multiLine: true,
    caseSensitive: false);

/// Finds out what one service of a group is and what it needs.
CheckedService analyseService(ServicePlace place, List<String> files,
    Map<String, String> contents) {
  final analysis = analyseCode(files, contents);
  final dockerfile = contents['Dockerfile'];
  final port = dockerfile == null
      ? analysis.port
      : exposedPort(dockerfile) ?? analysis.port;
  final needs = [
    for (final MapEntry(:key, :value) in contents.entries)
      if (!key.startsWith('src/') && !settingExamples.contains(key)) value,
  ].join('\n');
  final settings = [
    for (final MapEntry(:key, :value) in contents.entries)
      if (key.startsWith('src/')) value,
  ].join('\n');
  final database = _databases.entries
      .where((e) => e.value.hasMatch(needs))
      .firstOrNull
      ?.key;
  final needsRedis = _redis.hasMatch(needs);
  final pom = contents['pom.xml'] ?? '';
  final parent =
      RegExp(r'<parent>.*?</parent>', dotAll: true).firstMatch(pom)?.group(0);
  ServerCheck good(String text) => (result: CheckResult.good, text: text);
  ServerCheck warning(String text) => (result: CheckResult.warning, text: text);
  return (
    name: place.name,
    folder: place.folder,
    dockerfile: dockerfile,
    suggestion: analysis.dockerfile ?? '',
    port: port,
    isSpring: '$pom${contents['build.gradle'] ?? ''}'
            '${contents['build.gradle.kts'] ?? ''}'
        .contains(RegExp('spring-?boot|springframework\\.boot')),
    database: database,
    // Also such as jdbc:mysql://${DB_HOST:localhost}:3306/${DB_NAME:shop}
    databaseName: RegExp(r'jdbc:\w+://(?:\$\{[^}]*\}|[^/\s${])+/'
            r'(?:\$\{[^:}]*:)?([A-Za-z0-9_]+)')
        .firstMatch(settings)
        ?.group(1)
        ?.toLowerCase(),
    needsRedis: needsRedis,
    variables: {
      for (final match
          in RegExp(r'\$\{([A-Z][A-Z0-9_]*)').allMatches(settings))
        match[1]!,
      for (final file in settingExamples)
        for (final match in RegExp(r'^\s*([A-Z][A-Z0-9_]*)=', multiLine: true)
            .allMatches(contents[file] ?? ''))
          match[1]!,
    },
    findings: [
      analysis.kind == null
          ? warning('We don\'t know this kind of program')
          : good(analysis.kind!),
      if (port != null) good('It listens on port $port'),
      if (database != null) good('It uses ${database.label}'),
      if (needsRedis) good('It uses Redis'),
      if (parent != null && !parent.contains('spring-boot-starter-parent'))
        warning('It belongs to a larger Maven project. If building fails, it '
            'needs files from outside its folder.'),
      if (dockerfile != null)
        good('There is a Dockerfile. It is used as it is.')
      else ...[
        warning(analysis.dockerfile == null
            ? 'There is no Dockerfile. Write one below.'
            : 'There is no Dockerfile. We suggest one, which you can change.'),
        for (final text in analysis.warnings) warning(text),
      ],
    ],
  );
}
