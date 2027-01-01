import 'dart:convert';

import 'package:aqvionai/core/ssh/ssh_service.dart';

import 'fake_services.dart';

/// Answers like a server with Docker, whose clock says 12:00.
class FakeDocker {
  /// What the server says instead of its containers, such as `missing`.
  String? issue;
  final List<Map<String, dynamic>> containers = [
    container('shop', 'quay.io/co/shop:1.0',
        ports: {
          '80/tcp': [
            {'HostIp': '', 'HostPort': '8081'}
          ]
        },
        deploy: '8081|80|public|'),
    container('db', 'mysql', status: 'exited', code: 1),
    container('worker', 'worker:2', status: 'restarting', code: 3),
    container('old', 'nginx:1.27', status: 'exited'),
  ];

  /// The script of each deployment, and what described it.
  final List<String> scripts = [];
  final List<String> controlled = [];

  /// What Docker answers to the next change. Null if it does it.
  String? refusal;
  FakeLog? log;
  bool isDeploying = false;

  /// Why Docker does not describe its containers.
  String? readError;

  /// What Docker answers instead of describing its containers.
  String? strangeAnswer;
  String _about = '';

  static Map<String, dynamic> container(String name, String image,
          {String status = 'running',
          int code = 0,
          Map<String, dynamic>? ports,
          String? deploy,
          String health = '',
          bool memory = false,
          String error = ''}) =>
      {
        'id': 'id-$name',
        'name': '/$name',
        'image': image,
        'state': {
          'Status': status,
          'ExitCode': code,
          'OOMKilled': memory,
          'Error': error,
          'StartedAt': '2026-12-31T10:00:00.123456789Z',
          'FinishedAt': status == 'exited'
              ? '2026-12-31T11:30:00.5Z'
              : '0001-01-01T00:00:00Z',
          if (health.isNotEmpty) 'Health': {'Status': health},
        },
        'ports': ports,
        'labels': deploy == null ? null : {'ai.aqvion.deploy': deploy},
      };

  static final _control = RegExp(
      r"docker (start|stop|restart|rm|unpause) .*?id-([\w-]+)");

  SshResult? run(String command, String input) {
    SshResult answer(String output, [int exitCode = 0, String errors = '']) =>
        (exitCode: exitCode, output: output, errors: errors);
    if (command.contains('mkdir -p /run/aqvion-docker')) {
      if (isDeploying) return answer('', 30);
      scripts.add(input);
      _about = RegExp(r"([\w-]+\|(new|update)\|[^']+)").firstMatch(command)![1]!;
      isDeploying = true;
      return answer('');
    }
    if (command.contains('timeout 60 docker system df')) {
      return answer('1.5GB\n500MB\n0B\n');
    }
    if (_control.firstMatch(command) case final match?
        when !command.contains('docker ps')) {
      controlled.add('${match[1]} ${match[2]}');
      if (refusal case final text?) {
        return answer('', 1, 'Error response from daemon: $text\n');
      }
      final index = containers.indexWhere((c) => c['id'] == 'id-${match[2]}');
      switch (match[1]) {
        case 'rm':
          containers.removeAt(index);
        case 'stop':
          (containers[index]['state'] as Map)
            ..['Status'] = 'exited'
            ..['FinishedAt'] = '2026-12-31T12:00:00Z';
        default:
          (containers[index]['state'] as Map)
            ..['Status'] = 'running'
            ..['ExitCode'] = 0;
      }
      return answer('');
    }
    if (!command.contains('docker ps -aq')) return null;
    final job = isDeploying ? 'job=$_about\n' : '';
    if (issue case final issue?) return answer('@issue $issue\n$job');
    if (readError case final text?) return answer('@images 1\n', 0, text);
    if (strangeAnswer case final text?) return answer(text);
    return answer([
      '@now ${DateTime.utc(2026, 12, 31, 12).millisecondsSinceEpoch ~/ 1000}',
      '@containers',
      for (final container in containers) jsonEncode(container),
      '@last id-db Access denied: no password',
      '@last id-old bye',
      '@images 4',
      '@stats',
      'id-shop|1.25%|180MiB / 3.8GiB',
      job,
    ].join('\n'));
  }

  SshProcess? start(String command) =>
      command.contains('/run/aqvion-docker') || command.contains('docker logs')
          ? log = FakeLog(command)
          : null;

  /// Ends the deployment.
  void end(int exitCode) {
    isDeploying = false;
    log!.write('@@exit $exitCode\n');
  }
}
