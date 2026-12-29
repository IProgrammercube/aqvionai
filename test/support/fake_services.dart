import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:aqvionai/core/ssh/ssh_service.dart';

/// Answers like an Amazon Linux server with systemd, up for 1000 seconds.
class FakeServices {
  /// Answer to what the user may do: root, sudo or user. Null without systemd.
  String? access = 'sudo';

  /// Active and sub state of each loaded service.
  final Map<String, String> states = {
    'crond': 'active running',
    'mysqld': 'active running',
    'nginx': 'failed failed',
    'app': 'activating auto-restart',
    'sshd': 'active running',
    'setup': 'active exited',
  };

  /// What a service becomes when it is started.
  String afterStart = 'active running';
  int controlExitCode = 0;
  List<String> logFiles = [];
  final List<String> controlled = [];
  final List<FakeLog> logs = [];
  int readings = 0;

  static final _control =
      RegExp(r"systemctl --no-ask-password (\w+) -- .*?([\w@-]+)\.service");

  SshResult? run(String command) {
    SshResult answer(String output, [int exitCode = 0]) =>
        (exitCode: exitCode, output: output, errors: '');
    if (command.contains('/run/systemd/system')) {
      return answer('', access == null ? 1 : 0);
    }
    if (command.contains('sudo -n sh -c true')) return answer('$access\n');
    if (_control.firstMatch(command) case final match?) {
      controlled.add('${match[1]} ${match[2]}');
      if (controlExitCode == 0) {
        states[match[2]!] = match[1] == 'stop' ? 'inactive dead' : afterStart;
      }
      return answer('', controlExitCode);
    }
    if (command.contains('for f in')) return answer(logFiles.join('\n'));
    if (!command.contains('list-units')) return null;
    readings++;
    return answer('''
@uptime
1000.50 900.00
@units
${[
      for (final MapEntry(:key, :value) in states.entries)
        '${value.startsWith('failed') ? '● ' : ''}$key.service loaded $value The $key program',
    ].join('\n')}
missing.service not-found inactive dead missing.service
hidden.service masked inactive dead hidden.service
@files
nginx.service disabled disabled
mysqld.service enabled disabled
crond.service enabled enabled
redis.service disabled disabled
getty@.service enabled enabled
helper.service static -
@times
Id=mysqld.service
ActiveEnterTimestampMonotonic=400500000

ActiveEnterTimestampMonotonic=990000000
Id=crond.service

Id=nginx.service
ActiveEnterTimestampMonotonic=0
''');
  }

  SshProcess? start(String command) {
    if (!command.contains('journalctl') &&
        !command.contains('tail -n') &&
        !command.contains('cat -- ')) {
      return null;
    }
    final log = FakeLog(command);
    logs.add(log);
    return log;
  }
}

/// A log that the test writes.
class FakeLog implements SshProcess {
  FakeLog(this.command);

  final String command;
  final _output = StreamController<Uint8List>();
  int? exitCode = 0;
  bool stopped = false;

  void write(String text) => _output.add(utf8.encode(text));

  void entry(String message, {int priority = 6}) => write('${jsonEncode({
        '__REALTIME_TIMESTAMP': '1798500000000000',
        'SYSLOG_IDENTIFIER': 'nginx',
        'PRIORITY': '$priority',
        'MESSAGE': message,
      })}\n');

  void end() => _output.close();

  @override
  Stream<Uint8List> get output => _output.stream;

  @override
  Future<SshResult> get result async =>
      (exitCode: exitCode, output: '', errors: '');

  @override
  void stop() {
    stopped = true;
    if (!_output.isClosed) _output.close();
  }
}
