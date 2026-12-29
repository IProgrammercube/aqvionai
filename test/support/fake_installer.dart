import 'package:aqvionai/core/ssh/ssh_service.dart';

import 'fake_services.dart';

/// Answers like a small Red Hat server on which software can be installed.
class FakeInstaller {
  /// What the server says about itself, without its packages.
  Map<String, String> facts = {
    'id': 'rhel',
    'release': '9.6',
    'system': 'Red Hat Enterprise Linux 9.6 (Plow)',
    'memory': '900000',
    'swap': '0',
    'free': '${8 * 1024 * 1024}',
  };

  /// Mount, type, size and free space in KB, and whether it is temporary.
  List<String> disks = ['/|xfs|30000000|${8 * 1024 * 1024}|'];

  /// What fills the disk, in KB.
  String space = 'packageCache=307200\noldLogs=-50000\ncrashReports=20480\n'
      'folder=900000|/usr\nfolder=800000|/usr/lib\nfolder=600000|/home/me';

  /// Version line and packages of what is installed.
  final Map<String, (String, String)> installed = {
    'git': ('git version 2.47.3', 'git git-core'),
  };

  /// A job that was already running, as the server remembers it.
  String? runningJob;
  int launchExitCode = 0;
  String removal = 'git\nperl-Git';

  /// The scripts that were started, and what they say.
  final List<String> scripts = [];
  final List<FakeLog> logs = [];

  SshResult? run(String command, String input) {
    SshResult answer(String output, [int exitCode = 0]) =>
        (exitCode: exitCode, output: output, errors: '');
    if (command == 'id -un') return answer('ec2-user\n');
    if (command.contains('docker.version=')) {
      return answer([
        for (final MapEntry(:key, :value) in facts.entries) '$key=$value',
        for (final MapEntry(:key, :value) in installed.entries) ...[
          '$key.version=${value.$1}',
          '$key.packages=${value.$2}',
        ],
        for (final disk in disks) 'disk=$disk',
        if (runningJob != null) 'job=$runningJob',
      ].join('\n'));
    }
    if (command.contains('setsid')) {
      if (launchExitCode == 0) scripts.add(input);
      return answer('', launchExitCode);
    }
    if (command.contains('packageCache=')) return answer(space);
    if (command.contains('would_remove')) {
      return answer(removal, removal.startsWith('@@problem') ? 1 : 0);
    }
    return null;
  }

  SshProcess? start(String command) {
    if (!command.contains('aqvion-installer')) return null;
    final log = FakeLog(command);
    logs.add(log);
    return log;
  }
}
