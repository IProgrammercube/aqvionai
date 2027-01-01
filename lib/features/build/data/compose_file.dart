import 'package:aqvionai/features/build/model/stack.dart';

/// Reads settings such as `LOGIN_PORT` or `USER_SERVICE_URL` and fills them in
/// if they name another service of the group.
Map<String, String> linksOf(StackService service, StackOrder order) {
  final links = <String, String>{};
  for (final other in order.services) {
    if (other.name == service.name) continue;
    final full = other.name.toUpperCase().replaceAll('-', '_');
    for (final stem in {full, full.replaceFirst(RegExp(r'_(SERVICE|API)$'), '')}) {
      final host = ['${stem}_HOST', '${stem}_HOSTNAME']
          .where(service.variables.contains);
      for (final name in host) {
        links[name] = other.name;
      }
      // Together with a host, it is for the program. Alone, it is most likely
      // for a link in the browser.
      final port = host.isEmpty ? other.serverPort ?? other.port : other.port;
      if (port != null && service.variables.contains('${stem}_PORT')) {
        links['${stem}_PORT'] = '$port';
      }
      for (final name in ['${stem}_URL', '${stem}_URI', '${stem}_BASE_URL']) {
        if (other.port != null && service.variables.contains(name)) {
          links[name] = 'http://${other.name}:${other.port}';
        }
      }
    }
  }
  return links;
}

/// Settings of a service that the app knows by itself. Those that the user
/// enters are left out, as theirs count.
Map<String, String> environmentOf(StackService service, StackOrder order) {
  final own = {for (final line in service.settings) line.split('=').first};
  final database = service.usesDatabase ? order.database : null;
  return {
    if (database != null && service.isSpring) ...{
      'SPRING_DATASOURCE_URL': '${database.jdbc}://$databaseService:'
          '${database.port}/${order.databaseName}',
      'SPRING_DATASOURCE_USERNAME': 'app',
      'SPRING_DATASOURCE_PASSWORD': r'${DB_PASSWORD}',
    } else if (database != null) ...{
      'DB_HOST': databaseService,
      'DB_PORT': '${database.port}',
      'DB_NAME': order.databaseName,
      'DB_USER': 'app',
      'DB_PASSWORD': r'${DB_PASSWORD}',
      'DATABASE_URL': '${database.scheme}://app:\${DB_PASSWORD}@'
          '$databaseService:${database.port}/${order.databaseName}',
    },
    if (service.usesRedis && service.isSpring)
      'SPRING_DATA_REDIS_HOST': redisService
    else if (service.usesRedis) ...{
      'REDIS_HOST': redisService,
      'REDIS_PORT': '6379',
      'REDIS_URL': 'redis://$redisService:6379',
    },
    ...linksOf(service, order),
  }..removeWhere((name, _) => own.contains(name));
}

const _databaseParts = {
  StackDatabase.mysql: '''
      MYSQL_DATABASE: "@name"
      MYSQL_USER: "app"
      MYSQL_PASSWORD: "\${DB_PASSWORD}"
      MYSQL_RANDOM_ROOT_PASSWORD: "yes"
@health      test: ["CMD-SHELL", "MYSQL_PWD=\$\$MYSQL_PASSWORD mysqladmin ping -h 127.0.0.1 -u app --silent"]
''',
  StackDatabase.mariadb: '''
      MARIADB_DATABASE: "@name"
      MARIADB_USER: "app"
      MARIADB_PASSWORD: "\${DB_PASSWORD}"
      MARIADB_RANDOM_ROOT_PASSWORD: "yes"
@health      test: ["CMD", "healthcheck.sh", "--connect", "--innodb_initialized"]
''',
  StackDatabase.postgres: '''
      POSTGRES_DB: "@name"
      POSTGRES_USER: "app"
      POSTGRES_PASSWORD: "\${DB_PASSWORD}"
@health      test: ["CMD-SHELL", "pg_isready -h 127.0.0.1 -U app -d @name"]
''',
};

const _patience = '''
      interval: 5s
      timeout: 5s
      retries: 30
      start_period: 30s
''';

/// The Compose file for the repository. Says which files it needs next to it,
/// as they are not in Git.
String composeFileForGit(StackOrder order) => [
      '# Written by Aqvion AI, which runs these services with it.',
      '# To run it yourself: docker compose up -d',
      '# It needs these files next to it. Never put them into Git.',
      if (order.database != null) '#   .env with the line DB_PASSWORD=...',
      for (final service in order.services)
        '#   ${service.name}.env with its settings, or empty',
      composeFile(order),
    ].join('\n');

/// Writes the Compose file of a group. It holds no passwords; those are in
/// files next to it. For a test, nothing can be reached from outside, and
/// nothing starts again by itself.
String composeFile(StackOrder order, {bool isTest = false}) {
  final restart = isTest ? '"no"' : 'unless-stopped';
  final text = StringBuffer();
  if (!isTest) text.write('name: ${order.name}\n\n');
  text.write('services:\n');
  for (final service in order.services) {
    final environment = environmentOf(service, order);
    final waitsFor = [
      if (service.usesDatabase && order.database != null) databaseService,
      if (service.usesRedis) redisService,
    ];
    text
      ..write('  ${service.name}:\n')
      ..write('    image: ${service.fullImage}\n')
      ..write('    restart: $restart\n');
    if (service.serverPort != null && service.port != null && !isTest) {
      text
        ..write('    ports:\n')
        ..write('      - "${order.isPublic ? '' : '127.0.0.1:'}'
            '${service.serverPort}:${service.port}"\n');
    }
    if (environment.isNotEmpty) {
      text.write('    environment:\n');
      environment
          .forEach((name, value) => text.write('      $name: "$value"\n'));
    }
    text
      ..write('    env_file:\n')
      ..write('      - ${service.name}.env\n');
    if (waitsFor.isNotEmpty) {
      text.write('    depends_on:\n');
      for (final name in waitsFor) {
        text.write('      $name:\n        condition: service_healthy\n');
      }
    }
    text.write('\n');
  }
  final database = order.database;
  if (database != null) {
    final [settings, health] = _databaseParts[database]!
        .replaceAll('@name', order.databaseName)
        .split('@health');
    text.write('''
  # Has no ports, so only the services above can reach it.
  $databaseService:
    image: ${database.image}
    restart: $restart
    environment:
$settings    volumes:
      - db-data:${database.folder}
    healthcheck:
$health$_patience
''');
  }
  if (order.hasRedis) {
    text.write('''
  $redisService:
    image: redis:8
    restart: $restart
    volumes:
      - redis-data:/data
    healthcheck:
      test: ["CMD", "redis-cli", "ping"]
$_patience
''');
  }
  if (database != null || order.hasRedis) {
    text.write('# Keeps the data when the containers are replaced.\nvolumes:\n');
    if (database != null) text.write('  db-data:\n');
    if (order.hasRedis) text.write('  redis-data:\n');
  }
  return '${text.toString().trimRight()}\n';
}
