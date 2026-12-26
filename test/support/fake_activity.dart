import 'package:aqvionai/core/ssh/ssh_service.dart';

typedef FakeProcessInfo = ({
  int id,
  int parent,
  String name,
  String user,
  int ticks,
  int started,
  int kilobytes,
  String command,
});

/// Answers like an Ubuntu server on AWS with two cores. Each reading is
/// [secondsPerReading] later than the one before, at 100 ticks per second.
class FakeActivity {
  static const secondsPerReading = 2;

  /// Busy ticks per reading for each core, out of 200.
  List<int> busy = [100, 20];
  int received = 1024 * 1024;
  int sent = 512 * 1024;
  int availableKilobytes = 1500000;
  int diskUsedKilobytes = 5000000;
  bool isLinux = true;

  /// Exit code of the next attempts to stop a process.
  int stopExitCode = 0;
  int readings = 0;
  final List<String> stopped = [];

  /// Values of the first reading. The CPU ticks grow with [growth].
  List<FakeProcessInfo> processes = [
    (id: 1, parent: 0, name: 'systemd', user: 'root', ticks: 900, started: 5, kilobytes: 13000, command: '/sbin/init'),
    (id: 2, parent: 0, name: 'kthreadd', user: 'root', ticks: 1, started: 5, kilobytes: 0, command: '[kthreadd]'),
    (id: 700, parent: 1, name: 'sshd', user: 'ubuntu', ticks: 10, started: 900, kilobytes: 8000, command: 'sshd: ubuntu@notty'),
    (id: 812, parent: 1, name: 'mysqld', user: 'mysql', ticks: 5000, started: 950, kilobytes: 400000, command: '/usr/sbin/mysqld'),
    (id: 900, parent: 1, name: 'my (odd) app', user: 'ubuntu', ticks: 300, started: 1200, kilobytes: 60000, command: 'node /home/ubuntu/app/server.js --port 8080'),
    // The reading itself.
    (id: 5000, parent: 700, name: 'sh', user: 'ubuntu', ticks: 0, started: 9999, kilobytes: 1000, command: 'sh -c ...'),
    (id: 5001, parent: 5000, name: 'ps', user: 'ubuntu', ticks: 0, started: 9999, kilobytes: 1000, command: 'ps -eo'),
  ];

  /// Ticks that a process uses per reading.
  Map<int, int> growth = {812: 20, 900: 80};

  SshResult? run(String command) {
    SshResult answer(int exitCode, [String output = '']) =>
        (exitCode: exitCode, output: output, errors: '');
    if (command.contains('kill -')) {
      stopped.add(command);
      return answer(stopExitCode);
    }
    if (!command.contains('/proc/loadavg')) return null;
    if (!isLinux) return answer(0, '@me\n10 me\n@uptime\n@load\n@cpu\n@stat\n@ps\n');
    final n = readings++;
    String core(String name, int ticks) =>
        '$name ${1000 + n * ticks} 0 500 ${9000 + n * (200 * (name == 'cpu ' ? busy.length : 1) - ticks)} 100 0 0 0 0 0';
    final all = busy.fold(0, (sum, ticks) => sum + ticks);
    return answer(0, '''
@me
5000 ubuntu
@uptime
${(273600 + n * secondsPerReading).toStringAsFixed(2)} 500000.10
@load
0.52 0.31 0.20 2/180 5001
@cpu
${core('cpu ', all)}
${[for (final (i, ticks) in busy.indexed) core('cpu$i', ticks)].join('\n')}
@memory
MemTotal:        4000000 kB
MemFree:          300000 kB
MemAvailable:   $availableKilobytes kB
Buffers:           50000 kB
Cached:          1000000 kB
SwapTotal:             0 kB
SwapFree:              0 kB
@network
Inter-|   Receive                                                |  Transmit
 face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed
    lo: ${n * 999999999}     100    0    0    0     0          0         0 ${n * 999999999}     100    0    0    0     0       0          0
  ens5: ${7000 + n * received * secondsPerReading}  900    0    0    0     0          0         0 ${3000 + n * sent * secondsPerReading}     800    0    0    0     0       0          0
docker0: ${n * 999999999}     100    0    0    0     0          0         0 ${n * 999999999}     100    0    0    0     0       0          0
@io
   7       0 loop0 50 0 ${n * 99999} 10 0 0 0 0 0 10 10 0 0 0 0 0 0
 259       0 nvme0n1 5000 20 ${8000 + n * 4096} 900 7000 30 ${9000 + n * 8192} 800 0 700 1700 0 0 0 0 0 0
 259       1 nvme0n1p1 4900 20 ${7000 + n * 4096} 900 7000 30 ${9000 + n * 8192} 800 0 700 1700 0 0 0 0 0 0
@disks
Filesystem     1024-blocks    Used Available Capacity Mounted on
/dev/root         20000000 $diskUsedKilobytes ${20000000 - diskUsedKilobytes}      26% /
tmpfs              2000000       0   2000000       0% /dev/shm
/dev/loop0           26000   26000         0     100% /snap/amazon-ssm-agent/7993
/dev/nvme0n1p15     106832    6246    100586       6% /boot/efi
@users
1
@system
PRETTY_NAME="Ubuntu 24.04.1 LTS"
@stat
${[for (final p in processes) '${p.id} (${p.name}) S ${p.parent} 1 1 0 -1 4194560 100 0 0 0 ${p.ticks + n * (growth[p.id] ?? 0)} 0 0 0 20 0 1 0 ${p.started} 1000000 200 18446744073709551615 1 1 0'].join('\n')}
@ps
${[for (final p in processes) '${'${p.id}'.padLeft(7)} ${p.user.padRight(32)} ${'${p.kilobytes}'.padLeft(6)} ${p.command}'].join('\n')}
''');
  }
}
