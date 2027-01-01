import 'dart:convert';

import 'package:aqvionai/core/ssh/root_shell.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/model/container.dart';

/// What the server says about Docker. The lists are empty with an [issue].
typedef DockerReading = ({
  DockerIssue? issue,
  List<DockerContainer> containers,
  int images,

  /// Still running, for example from before the connection was lost.
  DeployPlan? deploying,
});

/// Containers of a connected server. Methods throw an [SshException] with a
/// message for the user if they fail.
class ServerDocker {
  ServerDocker(this._connection);

  final SshConnection _connection;
  RootShell? _root;

  late final _jobs = ServerJobs(_connection, 'aqvion-docker',
      busyMessage: 'Something else is still being deployed on this server.',
      failMessage: 'The server did not start the deployment.');

  /// Whether the user has the rights to deploy.
  bool get canDeploy => _root?.isAllowed ?? false;

  /// Only what is shown: a container's settings often hold passwords.
  /// Whole parts, as asking for a single value that a container doesn't have
  /// can make Docker refuse.
  static const _format = '{"id":{{json .Id}},"name":{{json .Name}},'
      '"image":{{json .Config.Image}},"state":{{json .State}},'
      '"ports":{{json .HostConfig.PortBindings}},'
      '"labels":{{json .Config.Labels}}}';

  /// Podman can pretend to be Docker.
  static final _readScript = '''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
docker --version 2>/dev/null | grep -q '^Docker version' || { echo "@issue missing"; exit 0; }
ids=\$(docker ps -aq --no-trunc 2>&1) || {
  case "\$ids" in *"ermission denied"*) echo "@issue denied";; *) echo "@issue stopped";; esac
  exit 0
}
echo "@now \$(date +%s)"
echo "@containers \$(echo "\$ids" | grep -c .)"
[ -z "\$ids" ] || docker container inspect --format ${shellQuote(_format)} \$ids
for id in \$(docker ps -aq --no-trunc --filter status=restarting --filter status=exited | head -n 20); do
  echo "@last \$id \$(docker logs --tail 10 "\$id" 2>&1 | grep -v '^[[:space:]]*\$' | tail -n 1 | tr -d '\\r' | cut -c1-300)"
done
echo "@images \$(docker image ls -q --no-trunc | sort -u | wc -l)"
echo "@stats"
[ -z "\$(docker ps -q)" ] || timeout 15 docker stats --no-stream --no-trunc --format '{{.ID}}|{{.CPUPerc}}|{{.MemUsage}}' 2>/dev/null
''';

  Future<DockerReading> read() async {
    final root = _root ??= await RootShell.of(_connection);
    final result = await _connection
        .run(root.wrap('$_readScript${_jobs.reportScript}\ntrue'));
    final DockerReading reading;
    try {
      reading = _parse(result.output);
    } catch (_) {
      // Otherwise the page would keep its old list without a word.
      throw const SshException('The containers could not be read, as Docker\'s '
          'answer has an unknown form.');
    }
    if (reading.issue == null && reading.containers.isEmpty) {
      final said = cleanServerText(result.errors.trim().split('\n').first);
      final count =
          RegExp(r'^@containers (\d+)', multiLine: true).firstMatch(result.output);
      if (said.isNotEmpty) {
        throw SshException(
            'The containers could not be read. Docker says: $said');
      }
      if (count != null && count[1] != '0') {
        throw SshException('This server has ${count[1]} containers, but Docker '
            'did not describe them.');
      }
    }
    return reading;
  }

  static DockerReading _parse(String output) {
    DockerIssue? issue;
    DeployPlan? deploying;
    var images = 0;
    var now = DateTime.now();
    final found = <Map<String, dynamic>>[];
    final usage = <String, (String, String)>{};
    final lastLines = <String, String>{};
    for (final line in const LineSplitter().convert(output)) {
      if (line.startsWith('{')) {
        found.add(jsonDecode(line) as Map<String, dynamic>);
      } else if (line.startsWith('@issue ')) {
        issue = DockerIssue.values.asNameMap()[line.substring(7)];
      } else if (line.startsWith('@images ')) {
        images = int.tryParse(line.substring(8).trim()) ?? 0;
      } else if (line.startsWith('@last ')) {
        final space = line.indexOf(' ', 6);
        if (space > 0) {
          lastLines[line.substring(6, space)] =
              cleanServerText(line.substring(space + 1)).trim();
        }
      } else if (line.startsWith('@now ')) {
        now = DateTime.fromMillisecondsSinceEpoch(
            (int.tryParse(line.substring(5)) ?? 0) * 1000);
      } else if (line.startsWith('job=')) {
        deploying = _decodePlan(line.substring(4));
      } else if (line.split('|') case [final id, final cpu, final memory]) {
        // Such as "180MiB / 3.8GiB".
        usage[id] = (cpu, memory.split('/').first.trim());
      }
    }
    return (
      issue: issue,
      images: images,
      deploying: deploying,
      containers: [
        for (final data in found) _container(
              data, usage[data['id']], lastLines[data['id']] ?? '', now),
      ]..sort((a, b) {
          final order = a.state.index.compareTo(b.state.index);
          return order != 0 ? order : a.name.compareTo(b.name);
        }),
    );
  }

  static DockerContainer _container(
      Map<String, dynamic> data, (String, String)? usage, String lastLine,
      DateTime now) {
    final details = data['state'] as Map<String, dynamic>;
    final health = details['Health'] as Map<String, dynamic>?;
    final labels = data['labels'] as Map<String, dynamic>?;
    final code = details['ExitCode'] as int? ?? 0;
    final error = cleanServerText(details['Error'] as String? ?? '');
    final isStopped = const {0, 130, 137, 143}.contains(code);
    final outOfMemory = details['OOMKilled'] == true;
    final state = switch (details['Status']) {
      'running' => health?['Status'] == 'unhealthy'
          ? ContainerState.unhealthy
          : ContainerState.running,
      'restarting' => ContainerState.restarting,
      'paused' => ContainerState.paused,
      _ => error.isEmpty && !outOfMemory && isStopped
          ? ContainerState.stopped
          : ContainerState.failed,
    };
    final problem = switch (state) {
      ContainerState.running || ContainerState.stopped => null,
      ContainerState.paused => 'Paused, so its program does nothing.',
      ContainerState.unhealthy => 'It runs, but its own check fails.',
      _ when outOfMemory => 'It ran out of memory.',
      _ when error.contains('port is already allocated') ||
            error.contains('address already in use') =>
        'Another program already uses its port.',
      _ when error.isNotEmpty => error,
      ContainerState.restarting =>
        'Its program keeps ending (code $code), so Docker starts it again '
            'and again.',
      _ => 'Its program ended with an error (code $code).',
    };
    final time = DateTime.tryParse(
        '${details[state.isActive ? 'StartedAt' : 'FinishedAt']}');
    final (image, version) = _splitImage(data['image'] as String? ?? '');
    return (
      id: data['id'] as String,
      name: (data['name'] as String).replaceFirst('/', ''),
      image: image,
      version: version,
      state: state,
      problem: problem,
      lastLine: problem == null || lastLine.isEmpty ? null : lastLine,
      // Docker writes the year 1 for "never".
      age: time == null || time.year < 2000
          ? null
          : Duration(
              seconds: now.difference(time).inSeconds.clamp(0, 1 << 40)),
      ports: _ports(data['ports']),
      cpu: state.isActive ? usage?.$1 : null,
      memory: state.isActive ? usage?.$2 : null,
      publishing: decodePublishing(labels?[deployLabel] as String?),
      registryUser: labels?[loginLabel] as String?,
    );
  }

  static (String, String) _splitImage(String image) {
    if (image.startsWith('sha256:')) return (image.substring(0, 19), '');
    final at = image.indexOf('@');
    final name = at < 0 ? image : image.substring(0, at);
    final colon = name.lastIndexOf(':');
    return colon > name.lastIndexOf('/')
        ? (name.substring(0, colon), name.substring(colon + 1))
        : (name, at < 0 ? 'latest' : '');
  }

  static List<String> _ports(Object? bindings) => [
        if (bindings is Map<String, dynamic>)
          for (final MapEntry(key: inside, value: outside) in bindings.entries)
            if (outside is List)
              for (final binding in outside.cast<Map<String, dynamic>>())
                if ('${binding['HostPort'] ?? ''}' case final port
                    when port.isNotEmpty)
                  inside.endsWith('/tcp') ? port : '$port/${inside.split('/').last}',
      ];

  /// Bytes that images, containers, volumes and the build cache need. It can
  /// take a while. Null if Docker does not say.
  Future<int?> readDiskUse() async {
    final result = await _connection.run(_root!.wrap(
        "timeout 60 docker system df --format '{{.Size}}' 2>/dev/null"));
    if (result.exitCode != 0) return null;
    const units = {'B': 1.0, 'KB': 1e3, 'MB': 1e6, 'GB': 1e9, 'TB': 1e12};
    var total = 0.0;
    for (final match in RegExp(r'^([\d.]+)([kKMGT]?B)', multiLine: true)
        .allMatches(result.output)) {
      total += (double.tryParse(match[1]!) ?? 0) *
          units[match[2]!.toUpperCase()]!;
    }
    return total.round();
  }

  /// Throws what Docker says if it does not do it.
  Future<void> control(DockerContainer container, ContainerAction action) async {
    final id = shellQuote(container.id);
    final settings = shellQuote('$settingsFolder/${container.name}.env');
    final result = await _connection.run(_root!.wrap(switch (action) {
      ContainerAction.start => container.state == ContainerState.paused
          ? 'docker unpause $id'
          // One with a mistake often ends right after its start.
          : 'docker start $id && sleep 2',
      ContainerAction.stop => 'docker stop $id',
      ContainerAction.restart => 'docker restart $id && sleep 2',
      // Without force, so one that was started meanwhile stays.
      ContainerAction.remove => container.publishing == null
          ? 'docker rm $id'
          : 'docker rm $id && rm -f $settings',
    }));
    if (result.exitCode == 0) return;
    final said = cleanServerText(result.errors.trim().split('\n').first)
        .replaceFirst(RegExp(r'^Error response from daemon: '), '');
    throw SshException(
        said.isEmpty ? 'Docker did not do this.' : 'Docker says: $said');
  }

  /// Starts a deployment that goes on even if the connection is lost.
  Future<DeployPlan> deploy(Deployment deployment, String host,
      {RegistryLogin? login}) async {
    final script = deployScript(deployment, host, login: login);
    final plan = (
      name: deployment.name,
      isUpdate: deployment.isUpdate,
      steps: script.steps,
    );
    await _jobs.launch(
        _root!,
        [plan.name, plan.isUpdate ? 'update' : 'new', ...plan.steps].join('|'),
        script.text);
    return plan;
  }

  Stream<JobEvent> follow() => _jobs.follow(_root!);

  static DeployPlan? _decodePlan(String text) {
    final parts = text.split('|');
    return parts.length < 3
        ? null
        : (
            name: parts[0],
            isUpdate: parts[1] == 'update',
            steps: parts.sublist(2),
          );
  }

  /// The latest lines of a container's log, then each new one. The program
  /// stops itself when the connection to it closes, as in Services & Logs.
  Future<SshProcess> followLog(String id) => _connection.start(_root!.wrap(
      'docker logs --tail 500 -f ${shellQuote(id)} 2>&1 & log=\$!; '
      'cat >/dev/null; kill \$log'));
}
