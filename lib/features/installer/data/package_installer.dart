import 'dart:convert';

import 'package:aqvionai/core/ssh/root_shell.dart';
import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/installer/data/install_scripts.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// What a running job says.
sealed class JobEvent {}

class JobStep extends JobEvent {
  JobStep(this.index);

  final int index;
}

class JobOutput extends JobEvent {
  JobOutput(this.line);

  final String line;
}

/// The script's own explanation of why it stops.
class JobProblem extends JobEvent {
  JobProblem(this.message);

  final String message;
}

/// Something to tell the user once everything has worked.
class JobResult extends JobEvent {
  JobResult(this.title, this.text);

  final String title;
  final String text;
}

class JobEnd extends JobEvent {
  JobEnd(this.exitCode);

  final int exitCode;
}

/// Installs software on a connected server. Methods throw an [SshException]
/// with a message for the user if they fail.
class PackageInstaller {
  PackageInstaller(this._connection);

  final SshConnection _connection;
  RootShell? _root;

  /// Only root can write here, and it is emptied when the server restarts.
  static const _folder = '/run/aqvion-installer';
  static const _endMarker = '@@exit ';
  static const _busyCode = 30;

  /// True in [_folder] until the job has written how it ended.
  static const _isRunning = '{ [ -f pid ] && kill -0 "\$(cat pid)" 2>/dev/null '
      '&& ! tail -n 1 log | grep -q "^$_endMarker"; }';

  Future<ServerInfo> inspect() async {
    final root = _root ??= await RootShell.of(_connection);
    final result = await _connection.run(root.wrap('${inspectScript()}\n'
        'if cd $_folder 2>/dev/null && $_isRunning; '
        'then echo "job=\$(cat meta)"; fi'));
    // With sudo, the script runs as root.
    final user = await _connection.run('id -un');
    final facts = <String, String>{};
    final disks = <ServerDisk>[];
    for (final line in const LineSplitter().convert(result.output)) {
      final equals = line.indexOf('=');
      if (equals < 1) continue;
      final name = line.substring(0, equals);
      final value = line.substring(equals + 1).trim();
      name == 'disk' ? disks.add(_disk(value)) : facts[name] = value;
    }
    int bytes(String name) => (int.tryParse(facts[name] ?? '') ?? 0) * 1024;
    final id = facts['id'] ?? '';
    return (
      family: _family(id, facts['release'] ?? ''),
      systemId: id,
      system: facts['system'] ?? 'This system',
      user: user.output.trim(),
      isAllowed: root.isAllowed,
      memoryBytes: bytes('memory'),
      swapBytes: bytes('swap'),
      freeBytes: bytes('free'),
      disks: disks,
      installed: {
        for (final package in ServerPackage.values)
          package: ?_installed(
              facts['${package.name}.version'] ?? '',
              facts['${package.name}.packages'] ?? ''),
      },
      folders: {
        for (final package in ServerPackage.values)
          package: ?facts['${package.name}.folder'],
      },
      javaHome: facts['javaHome'],
      runningJob: _decodePlan(facts['job']),
    );
  }

  static ServerDisk _disk(String text) {
    final [mount, type, total, free, temporary] = text.split('|');
    return (
      mount: mount,
      type: type,
      totalBytes: int.parse(total) * 1024,
      freeBytes: int.parse(free) * 1024,
      isTemporary: temporary.isNotEmpty,
    );
  }

  /// What fills the main disk. Takes a while on large disks.
  Future<SpaceReport> measureSpace() async {
    final result = await _connection.run(_root!.wrap(spaceScript()));
    final cleanable = <CleanupKind, int>{};
    final folders = <({String path, int bytes})>[];
    for (final line in const LineSplitter().convert(result.output)) {
      final equals = line.indexOf('=');
      if (equals < 1) continue;
      final name = line.substring(0, equals);
      final value = line.substring(equals + 1);
      if (name == 'folder') {
        final bar = value.indexOf('|');
        folders.add((
          path: value.substring(bar + 1),
          bytes: (int.tryParse(value.substring(0, bar)) ?? 0) * 1024,
        ));
      } else if (CleanupKind.values.asNameMap()[name] case final kind?) {
        final bytes = (int.tryParse(value) ?? 0) * 1024;
        // Less is not worth a job.
        if (bytes >= 1024 * 1024) cleanable[kind] = bytes;
      }
    }
    return (cleanable: cleanable, largest: _mostSpecific(folders));
  }

  /// Leaves out folders whose size comes mostly from one folder in them.
  static List<({String path, int bytes})> _mostSpecific(
          List<({String path, int bytes})> folders) =>
      [
        for (final folder in folders)
          if (!folders.any((other) =>
              other.path.startsWith('${folder.path}/') &&
              other.bytes > folder.bytes * 0.7))
            folder,
      ].take(8).toList();

  static LinuxFamily? _family(String id, String release) => switch (id) {
        'ubuntu' || 'debian' => LinuxFamily.debian,
        'rhel' || 'centos' || 'rocky' || 'almalinux' || 'fedora' =>
          LinuxFamily.redHat,
        'amzn' when release == '2023' => LinuxFamily.amazon,
        _ => null,
      };

  static InstalledPackage? _installed(String version, String packages) {
    if (version.isEmpty) return null;
    return (
      version: RegExp(r'\d+(\.\d+)*').firstMatch(version)?[0] ?? '',
      packages: packages.isEmpty ? const [] : packages.split(' '),
    );
  }

  /// Everything that removing [package] would remove.
  Future<List<String>> previewRemoval(
      ServerPackage package, ServerInfo info) async {
    final result = await _connection.run(
        _root!.wrap('bash -c ${shellQuote(removalPreview(package, info))}'));
    final lines = const LineSplitter().convert(result.output);
    for (final line in lines) {
      if (line.startsWith(problemMarker)) {
        throw SshException(line.substring(problemMarker.length));
      }
    }
    if (result.exitCode != 0 || lines.isEmpty) {
      throw const SshException(
          'The server could not work out what would be removed.');
    }
    return lines..sort();
  }

  /// Starts [script] on the server, where it continues even if the connection
  /// is lost. Follow it with [follow].
  Future<void> launch(JobPlan plan, String script) async {
    final launcher = '''
umask 077
mkdir -p $_folder && cd $_folder || exit 1
if $_isRunning; then exit $_busyCode; fi
rm -f pid
cat > script
printf '%s' ${shellQuote(_encodePlan(plan))} > meta
: > log
( setsid bash -c '
  echo \$\$ > pid
  umask 022
  (cd / && bash $_folder/script) >> log 2>&1 < /dev/null
  code=\$?
  echo "$_endMarker\$code" >> log
  rm -f script pid
' > /dev/null 2>&1 < /dev/null & )
n=0
while [ ! -s pid ] && [ ! -s log ] && [ \$n -lt 50 ]; do sleep 0.1; n=\$((n+1)); done
''';
    final result =
        await _connection.run(_root!.wrap(launcher), input: script);
    if (result.exitCode == _busyCode) {
      throw const SshException(
          'Another installation is still running on this server.');
    }
    if (result.exitCode != 0) {
      throw const SshException('The server did not start the installation.');
    }
  }

  /// Reports the job from its beginning. Ends without a [JobEnd] if the
  /// connection is lost or the server stopped the job.
  Stream<JobEvent> follow() async* {
    final process = await _connection.start(_root!.wrap(
        'cd $_folder || exit 1; if pid=\$(cat pid 2>/dev/null); '
        'then tail -n +1 -f --pid="\$pid" log; else cat log; fi'));
    try {
      await for (final line in serverLines(process.output)) {
        if (line.startsWith(_endMarker)) {
          yield JobEnd(
              int.tryParse(line.substring(_endMarker.length).trim()) ?? 1);
          return;
        }
        yield line.startsWith(stepMarker)
            ? JobStep(
                int.tryParse(line.substring(stepMarker.length).trim()) ?? 0)
            : line.startsWith(problemMarker)
                ? JobProblem(line.substring(problemMarker.length))
                : line.startsWith(resultMarker)
                    ? _result(line.substring(resultMarker.length))
                    : JobOutput(cleanServerText(line));
      }
    } finally {
      process.stop();
    }
  }

  static JobResult _result(String line) {
    final bar = line.indexOf('|');
    return JobResult(
        line.substring(0, bar < 0 ? line.length : bar), line.substring(bar + 1));
  }

  static String _encodePlan(JobPlan plan) =>
      [plan.package?.name ?? '-', plan.kind.name, ...plan.steps].join('|');

  static JobPlan? _decodePlan(String? text) {
    final parts = text?.split('|') ?? const [];
    if (parts.length < 3) return null;
    final package = ServerPackage.values.asNameMap()[parts[0]];
    final kind = JobKind.values.asNameMap()[parts[1]];
    return kind == null || (package == null && kind != JobKind.cleanUp)
        ? null
        : (package: package, kind: kind, steps: parts.sublist(2));
  }
}

/// Why a job failed, in plain words, from the last lines it wrote. Null if
/// they don't tell.
String? explainFailure(Iterable<String> lines, int? exitCode) {
  final text = lines.join('\n').toLowerCase();
  bool has(String part) => text.contains(part);
  if (exitCode == 137 || has('killed') || has('cannot allocate memory')) {
    return 'The server ran out of memory. Add swap or use a larger server.';
  }
  if (has('no space left')) return 'The disk of the server is full.';
  if (has('could not get lock') || has('waiting for process with pid')) {
    return 'The server is busy with another installation or update. Try again '
        'in a few minutes.';
  }
  if (has('could not resolve') || has('temporary failure resolving') ||
      has('connection timed out') || has('failed to connect')) {
    return 'The server can\'t reach the internet to download packages.';
  }
  if (has('address already in use')) {
    return 'Another program already uses the port that it needs.';
  }
  if (has('remove is disabled')) {
    return 'This would replace other packages on the server, so nothing was '
        'installed. The output names them.';
  }
  return null;
}
