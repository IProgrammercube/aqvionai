import 'dart:convert';

import 'package:aqvionai/core/ssh/ssh_service.dart';

import 'fake_services.dart';

/// Answers like a server that builds and runs groups of services.
class FakeStack {
  /// What the server lacks, such as `composeMissing`.
  String? issue;

  /// The files of each folder in the repository.
  final Map<String, Map<String, String>> folders = {
    for (final (name, other) in [('login', 'REGISTRATION'), ('registration', 'LOGIN')])
      '$name-service': {
        'pom.xml': '<artifactId>spring-boot</artifactId>'
            '<artifactId>mysql-connector-j</artifactId>',
        'src/main/resources/application.properties':
            'spring.datasource.url=jdbc:mysql://\${DB_HOST:localhost}/\${DB_NAME:users}\n'
                'other=\${${other}_PORT:1}\n',
        if (name == 'login') 'Dockerfile': 'FROM x\nEXPOSE 8080\n',
      },
  };

  /// What `docker ps` says about each group.
  final Map<String, List<String>> groups = {};
  /// The Compose file in the repository.
  String? composeFile;
  String? refusal;
  final List<String> scripts = [];
  final List<String> controlled = [];
  FakeLog? log;
  bool isWorking = false;
  String about = '';

  SshResult? run(String command, String input) {
    SshResult answer(String output, [int exitCode = 0]) =>
        (exitCode: exitCode, output: output, errors: '');
    if (command.contains('mkdir -p /run/aqvion-stack')) {
      if (isWorking) return answer('', 30);
      scripts.add(input);
      about = RegExp(r"([\w-]+\|(build)?\|(deploy)?\|[^']+)'")
          .firstMatch(command)![1]!;
      isWorking = true;
      return answer('');
    }
    if (command.contains('@issue composeMissing')) {
      return answer([
        if (issue != null) '@issue $issue',
        for (final MapEntry(:key, :value) in groups.entries) ...[
          '@group $key',
          for (final member in value) '@member $member',
        ],
        if (isWorking) 'job=$about',
      ].join('\n'));
    }
    if (command.contains('docker compose -p')) {
      controlled.add(command);
      return answer('');
    }
    if (input.contains(' docker-compose.yml"') && input.contains('git push')) {
      scripts.add(input);
      if (refusal case final problem?) return answer('@@problem $problem\n', 1);
      composeFile = utf8.decode(base64.decode(
          RegExp(r"'([A-Za-z0-9+/=]+)' \| base64 -d").firstMatch(input)![1]!));
      return answer('@@commit ${'b' * 40}\n');
    }
    if (!command.contains('bash -s') || !input.contains('find_folder')) {
      return null;
    }
    scripts.add(input);
    if (refusal case final problem?) return answer('@@problem $problem\n', 1);
    return answer([
      '@@commit ${'a' * 40}',
      '@@branch userservice',
      if (composeFile != null) '@@compose',
      for (final match
          in RegExp(r"^look '([^']+)'", multiLine: true).allMatches(input)) ...[
        '@@service ${match[1]}',
        for (final MapEntry(:key, :value) in folders[match[1]]!.entries) ...[
          '@@file $key',
          '@@content $key|${base64.encode(utf8.encode(value))}',
        ],
      ],
    ].join('\n'));
  }

  SshProcess? start(String command) =>
      command.contains('/run/aqvion-stack') ? log = FakeLog(command) : null;

  void end(int exitCode) {
    isWorking = false;
    log!.write('@@exit $exitCode\n');
  }
}
