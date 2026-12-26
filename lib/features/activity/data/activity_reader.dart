import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/activity/model/server_activity.dart';

/// Reads what a connected Linux server is doing. Methods throw an
/// [SshException] with a message for the user if they fail.
class ActivityReader {
  ActivityReader(this._connection);

  final SshConnection _connection;
  _Counters? _previous;

  /// Only uses files and programs that every common Linux has.
  static const _script = r'''
echo "@me"; echo "$$ $(id -un)"
echo "@uptime"; cat /proc/uptime
echo "@load"; cat /proc/loadavg
echo "@cpu"; grep "^cpu" /proc/stat
echo "@memory"; cat /proc/meminfo
echo "@network"; cat /proc/net/dev
echo "@io"; cat /proc/diskstats
echo "@disks"; df -Pkl
echo "@users"; who | wc -l
echo "@system"; grep "^PRETTY_NAME=" /etc/os-release
echo "@stat"; cat /proc/[0-9]*/stat
echo "@ps"; ps -eo pid=,user:32=,rss=,args= | cut -c1-400
''';

  /// Forgets the last reading, so that rates don't cover a long pause.
  void restart() => _previous = null;

  Future<ServerActivity> read() async {
    final result = await _connection
        .run('LC_ALL=C sh -c ${shellQuote(_script)} 2>/dev/null');
    final sections = _sections(result.output);
    final cpu = sections['cpu'] ?? const [];
    if (cpu.isEmpty) {
      throw const SshException(
          'This server does not show its activity. Only Linux servers do.');
    }

    final counters = _Counters(
      uptime: double.parse(sections['uptime']!.first.split(' ').first),
      cores: [for (final line in cpu) _cpuTicks(line)],
      network: _network(sections['network'] ?? const []),
      disk: _diskBytes(sections['io'] ?? const []),
      processes: {
        for (final process
            in (sections['stat'] ?? const []).map(_processTicks).nonNulls)
          process.id: process,
      },
    );
    final previous = _previous;
    _previous = counters;
    final cores = previous == null
        ? const <double>[]
        : [
            for (final (i, core) in counters.cores.indexed)
              if (i < previous.cores.length)
                percent(core.busy - previous.cores[i].busy,
                    core.total - previous.cores[i].total),
          ];
    final seconds =
        previous == null ? 0.0 : counters.uptime - previous.uptime;
    Speeds? speeds(_Bytes now, _Bytes? before) => before == null || seconds <= 0
        ? null
        : (
            // Counters start again when a network card is reset.
            incoming: ((now.incoming - before.incoming) / seconds)
                .clamp(0, double.infinity),
            outgoing: ((now.outgoing - before.outgoing) / seconds)
                .clamp(0, double.infinity),
          );

    final system = sections['system']?.firstOrNull ?? '';
    return ServerActivity(
      time: DateTime.now(),
      system: system.isEmpty
          ? 'Linux'
          : system.substring(system.indexOf('=') + 1).replaceAll('"', ''),
      uptime: Duration(seconds: counters.uptime.toInt()),
      load: [
        for (final value
            in (sections['load']?.firstOrNull ?? '').split(' ').take(3))
          ?double.tryParse(value),
      ],
      users: int.tryParse(sections['users']?.firstOrNull?.trim() ?? '') ?? 0,
      cpu: cores.firstOrNull,
      cores: cores.skip(1).toList(),
      memory: _memory(sections['memory'] ?? const []),
      disks: _disks(sections['disks'] ?? const []),
      network: speeds(counters.network, previous?.network),
      diskSpeed: speeds(counters.disk, previous?.disk),
      processes: _processes(sections, counters, previous),
    );
  }

  /// The lines after each "@name" line. Each section starts only once, so an
  /// odd process name can't replace one.
  static Map<String, List<String>> _sections(String output) {
    final sections = <String, List<String>>{};
    var lines = <String>[];
    for (final line in output.split('\n')) {
      if (line.startsWith('@') && !sections.containsKey(line.substring(1))) {
        sections[line.substring(1)] = lines = [];
      } else if (line.trim().isNotEmpty) {
        lines.add(line);
      }
    }
    return sections;
  }

  static List<String> _words(String line) => line.trim().split(RegExp(r'\s+'));

  /// From a line of /proc/stat: user, nice, system, idle, iowait, irq,
  /// softirq, steal. What follows is already part of user and nice.
  static ({int busy, int total}) _cpuTicks(String line) {
    final ticks = _words(line).skip(1).take(8).map(int.parse).toList();
    final total = ticks.fold(0, (sum, value) => sum + value);
    final idle = ticks[3] + (ticks.length > 4 ? ticks[4] : 0);
    return (busy: total - idle, total: total);
  }

  /// Virtual cards are left out, as their traffic also passes a real one.
  static final _virtualCard =
      RegExp(r'^(lo|veth|docker|br-|virbr|cni|flannel|cali|tunl|kube)');

  static _Bytes _network(List<String> lines) {
    var (incoming, outgoing) = (0, 0);
    for (final line in lines) {
      final colon = line.indexOf(':');
      if (colon < 0 || _virtualCard.hasMatch(line.trimLeft())) continue;
      final values = _words(line.substring(colon + 1));
      if (values.length < 9) continue;
      incoming += int.tryParse(values[0]) ?? 0;
      outgoing += int.tryParse(values[8]) ?? 0;
    }
    return (incoming: incoming, outgoing: outgoing);
  }

  static final _virtualDisk = RegExp(r'^(loop|ram|zram|dm-|md|sr|fd)');
  static final _partition = RegExp(r'^p?\d+$');

  static _Bytes _diskBytes(List<String> lines) {
    final disks = {
      for (final line in lines)
        if (_words(line) case final words when words.length >= 10)
          if (!_virtualDisk.hasMatch(words[2])) words[2]: words,
    };
    var (incoming, outgoing) = (0, 0);
    for (final MapEntry(key: name, value: words) in disks.entries) {
      // Partitions are already counted with their disk.
      if (disks.keys.any((disk) =>
          disk != name &&
          name.startsWith(disk) &&
          _partition.hasMatch(name.substring(disk.length)))) {
        continue;
      }
      // The kernel always counts in blocks of 512 bytes here.
      incoming += (int.tryParse(words[5]) ?? 0) * 512;
      outgoing += (int.tryParse(words[9]) ?? 0) * 512;
    }
    return (incoming: incoming, outgoing: outgoing);
  }

  static MemoryUse _memory(List<String> lines) {
    final values = {
      for (final line in lines)
        if (_words(line) case [final name, final kilobytes, ...])
          name: (int.tryParse(kilobytes) ?? 0) * 1024,
    };
    int value(String name) => values['$name:'] ?? 0;
    final total = value('MemTotal');
    // Memory used for caching is given back when needed.
    final available = values['MemAvailable:'] ??
        value('MemFree') + value('Buffers') + value('Cached');
    return (
      used: total - available,
      total: total,
      swapUsed: value('SwapTotal') - value('SwapFree'),
      swapTotal: value('SwapTotal'),
    );
  }

  static final _diskLine =
      RegExp(r'^(.+?)\s+(\d+)\s+(\d+)\s+(-?\d+)\s+\d+%\s+(/.*)$');

  static List<DiskUse> _disks(List<String> lines) {
    final devices = <String>{};
    return [
      for (final line in lines)
        if (_diskLine.firstMatch(line) case final match?)
          if ((match[1]!.startsWith('/dev/') &&
                      !match[1]!.startsWith('/dev/loop') ||
                  match[5] == '/') &&
              // The same disk can appear in several folders.
              devices.add(match[1]!))
            (
              folder: match[5]!,
              used: int.parse(match[3]!) * 1024,
              available: int.parse(match[4]!) * 1024,
              total: int.parse(match[2]!) * 1024,
            ),
    ];
  }

  /// From the stat file of a process. The name is in brackets and can contain anything.
  static _ProcessTicks? _processTicks(String line) {
    final (open, close) = (line.indexOf('('), line.lastIndexOf(')'));
    if (open < 0 || close < open) return null;
    final id = int.tryParse(line.substring(0, open).trim());
    final fields = _words(line.substring(close + 1));
    if (id == null || fields.length < 20) return null;
    return (
      id: id,
      parent: int.tryParse(fields[1]) ?? 0,
      name: line.substring(open + 1, close),
      ticks: (int.tryParse(fields[11]) ?? 0) + (int.tryParse(fields[12]) ?? 0),
      started: int.tryParse(fields[19]) ?? 0,
    );
  }

  static final _processLine = RegExp(r'^\s*(\d+)\s+(\S+)\s+(\d+)\s+(.*)$');

  /// Stopping these would break the server or end the connection to it.
  static final _vital = RegExp(r'^(systemd|init|sshd|dbus|\(sd-pam\))');

  static List<ServerProcess> _processes(Map<String, List<String>> sections,
      _Counters counters, _Counters? previous) {
    final me = _words(sections['me']?.firstOrNull ?? '');
    final ownId = int.tryParse(me.first);
    final user = me.last;
    final ticks = previous == null
        ? 0
        : counters.cores.first.total - previous.cores.first.total;
    return [
      for (final line in sections['ps'] ?? const <String>[])
        if (_processLine.firstMatch(line) case final match?)
          if (counters.processes[int.parse(match[1]!)] case final process?)
            // Leaves out this reading itself, and parts of the kernel, which
            // have no memory of their own.
            if (process.id != ownId &&
                process.parent != ownId &&
                match[3] != '0')
              ServerProcess(
                id: process.id,
                started: process.started,
                name: process.name,
                command: match[4]!,
                user: match[2]!,
                cpu: previous == null
                    ? null
                    : percent(process.ticks - _ticksBefore(previous, process),
                        ticks),
                memory: int.parse(match[3]!) * 1024,
                canStop: process.id != 1 &&
                    (user == 'root' || user == match[2]) &&
                    !_vital.hasMatch(process.name),
              ),
    ];
  }

  /// Zero for a process that started since then.
  static int _ticksBefore(_Counters previous, _ProcessTicks process) {
    final before = previous.processes[process.id];
    return before?.started == process.started ? before!.ticks : 0;
  }

  /// Asks a process to end, or ends it at once with [force].
  Future<void> stop(ServerProcess process, {bool force = false}) async {
    if (!process.canStop) {
      throw const SshException('This process can\'t be stopped here.');
    }
    // Its number may belong to another process by now, so the start time is
    // compared first.
    final script = 's=\$(cat /proc/${process.id}/stat) || exit 17; '
        '[ "\$(echo "\${s##*) }" | cut -d" " -f20)" = "${process.started}" ] '
        '|| exit 17; kill -${force ? 'KILL' : 'TERM'} ${process.id}';
    final result = await _connection.run('sh -c ${shellQuote(script)}');
    if (result.exitCode == 0) return;
    throw SshException(result.exitCode == 17
        ? 'This process has already ended.'
        : 'The server did not allow this process to be stopped.');
  }
}

typedef _Bytes = ({int incoming, int outgoing});

typedef _ProcessTicks = ({
  int id,
  int parent,
  String name,
  int ticks,
  int started,
});

/// Values that only grow. [cores] starts with all cores together.
class _Counters {
  const _Counters({
    required this.uptime,
    required this.cores,
    required this.network,
    required this.disk,
    required this.processes,
  });

  /// In seconds.
  final double uptime;
  final List<({int busy, int total})> cores;
  final _Bytes network;
  final _Bytes disk;
  final Map<int, _ProcessTicks> processes;
}
