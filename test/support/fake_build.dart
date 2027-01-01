import 'dart:convert';

import 'package:aqvionai/core/ssh/ssh_service.dart';

import 'fake_services.dart';

/// Answers like a server that gets code from Git and builds images.
class FakeBuild {
  /// What the server lacks, such as `gitMissing`.
  String? issue;

  /// The files of the repository, with their contents.
  final Map<String, String> files = {
    'pom.xml': '<artifactId>spring-boot</artifactId>'
        '<java.version>17</java.version>',
    'src/main/resources/application.properties': r'server.port=${PORT:9000}',
    'src/Shop.java': '',
  };
  List<String> secrets = [];

  /// Why the code can't be fetched or changed, and how the script ends then.
  (int, String)? refusal;

  /// All scripts, in the order in which they were given.
  final List<String> scripts = [];
  FakeLog? log;
  bool isBuilding = false;
  String about = '';

  SshResult? run(String command, String input) {
    SshResult answer(String output, [int exitCode = 0]) =>
        (exitCode: exitCode, output: output, errors: '');
    if (command.contains('mkdir -p /run/aqvion-build')) {
      if (isBuilding) return answer('', 30);
      scripts.add(input);
      about = RegExp(r"(shop\|[^']+)'").firstMatch(command)![1]!;
      isBuilding = true;
      return answer('');
    }
    if (command.contains('@issue dockerMissing')) {
      return answer('${issue == null ? '' : '@issue $issue\n'}'
          '${isBuilding ? 'job=$about\n' : ''}');
    }
    if (!command.contains('bash -s')) return null;
    scripts.add(input);
    if (refusal case (final code, final problem)?) {
      return answer('fatal: it says no\n@@problem $problem\n', code);
    }
    if (input.contains('commit -q -m')) {
      files['Dockerfile'] = utf8.decode(base64.decode(
          RegExp(r"printf '%s' '([^']+)' \| base64 -d").firstMatch(input)![1]!));
      return answer('@@commit ${'b' * 40}\n');
    }
    return answer([
      '@@commit ${(files.containsKey('Dockerfile') ? 'b' : 'a') * 40}',
      '@@branch master',
      for (final name in files.keys) '@@file $name',
      for (final MapEntry(:key, :value) in files.entries)
        '@@content $key|${base64.encode(utf8.encode(value))}',
      for (final secret in secrets) '@@secret $secret',
    ].join('\n'));
  }

  SshProcess? start(String command) =>
      command.contains('/run/aqvion-build') ? log = FakeLog(command) : null;

  void end(int exitCode) {
    isBuilding = false;
    log!.write('@@exit $exitCode\n');
  }
}
