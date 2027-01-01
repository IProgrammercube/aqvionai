import 'dart:convert';

import 'package:aqvionai/core/ssh/root_shell.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/build/data/build_scripts.dart';
import 'package:aqvionai/features/build/data/code_analysis.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/data/server_docker.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// The Git server wants another login.
class GitLoginNeeded extends SshException {
  const GitLoginNeeded(super.message);
}

/// Runs a script and returns what it says behind markers.
Future<List<String>> askServer(
    SshConnection connection, RootShell root, String script) async {
  final result = await connection.run(root.wrap('bash -s'),
      input: script, timeout: const Duration(minutes: 6));
  final lines = const LineSplitter().convert(result.output);
  if (result.exitCode == 0) return lines;
  final problem = lines
      .where((line) => line.startsWith(problemMarker))
      .map((line) => cleanServerText(line.substring(problemMarker.length)))
      .firstOrNull;
  if (result.exitCode == loginNeededCode && problem != null) {
    throw GitLoginNeeded(problem);
  }
  final said = [
    for (final line in lines)
      if (!line.startsWith('@@') && line.trim().isNotEmpty)
        cleanServerText(line),
  ];
  throw SshException(problem == null
      ? 'The server could not do this.'
      : [
          problem.replaceFirst(' See the lines above.', ''),
          if (problem.contains('See the lines above'))
            'It says: ${said.take(3).join(' ')}',
        ].join(' '));
}

/// Builds images on a connected server. Methods throw an [SshException] with a
/// message for the user if they fail.
class ServerBuild {
  ServerBuild(this._connection);

  final SshConnection _connection;
  RootShell? _root;

  late final _jobs = ServerJobs(_connection, 'aqvion-build',
      busyMessage: 'Something else is still being built on this server.',
      failMessage: 'The server did not start to build.');

  static const _checkScript = '''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
if ! docker --version 2>/dev/null | grep -q '^Docker version'; then echo "@issue dockerMissing"
elif ! docker info >/dev/null 2>&1; then echo "@issue dockerStopped"
elif ! command -v git >/dev/null; then echo "@issue gitMissing"; fi
''';

  /// What is missing, and what is being built, for example from before the
  /// connection was lost.
  Future<({BuildIssue? issue, BuildPlan? building})> checkServer() async {
    final root = _root ??= await RootShell.of(_connection);
    if (!root.isAllowed) return (issue: BuildIssue.rights, building: null);
    final result = await _connection
        .run(root.wrap('$_checkScript${_jobs.reportScript}\ntrue'));
    BuildIssue? issue;
    BuildPlan? building;
    for (final line in const LineSplitter().convert(result.output)) {
      if (line.startsWith('@issue ')) {
        issue = BuildIssue.values.asNameMap()[line.substring(7).trim()];
      } else if (line.startsWith('job=')) {
        building = _decodePlan(line.substring(4));
      }
    }
    return (issue: issue, building: building);
  }

  static String? _after(List<String> lines, String marker) => lines
      .where((line) => line.startsWith(marker))
      .firstOrNull
      ?.substring(marker.length);

  /// Fetches the code, looks at it and removes it from the server again.
  Future<CheckedCode> checkCode(CodeSource source, GitLogin? login) async {
    final lines = await askServer(_connection, _root!, checkCodeScript(source, login));
    final files = <String>[];
    final contents = <String, String>{};
    final secrets = <String>[];
    for (final line in lines) {
      if (line.startsWith(fileMarker)) {
        files.add(line.substring(fileMarker.length));
      } else if (line.startsWith(secretMarker)) {
        secrets.add(cleanServerText(line.substring(secretMarker.length)));
      } else if (line.startsWith(contentMarker)) {
        final bar = line.lastIndexOf('|');
        contents[line.substring(contentMarker.length, bar)] = utf8.decode(
            base64.decode(line.substring(bar + 1)),
            allowMalformed: true);
      }
    }
    final commit = _after(lines, commitMarker)?.trim();
    if (commit == null || files.isEmpty) {
      throw const SshException('There are no files in this place.');
    }
    final analysis = analyseCode(files, contents);
    final dockerfile = contents['Dockerfile'];
    final port = dockerfile == null
        ? analysis.port
        : exposedPort(dockerfile) ?? analysis.port;
    ServerCheck good(String text) => (result: CheckResult.good, text: text);
    ServerCheck warning(String text) =>
        (result: CheckResult.warning, text: text);
    return (
      source: source,
      commit: commit,
      branch: _after(lines, branchMarker)?.trim() ?? source.branch,
      dockerfile: dockerfile,
      suggestion: analysis.dockerfile ?? '',
      port: port,
      files: files,
      findings: [
        analysis.kind == null
            ? warning('We don\'t know this kind of program')
            : good(analysis.kind!),
        if (port != null) good('It listens on port $port'),
        secrets.isEmpty
            ? good('No passwords or keys found in the code')
            : warning('This looks like a password or key: '
                '${secrets.join(', ')}. Everyone who gets the code or the '
                'image can read it.'),
        if (dockerfile != null)
          good('There is a Dockerfile. It is used as it is.')
        else ...[
          warning(analysis.dockerfile == null
              ? 'There is no Dockerfile. Write one below.'
              : 'There is no Dockerfile. We suggest the one below, which you '
                  'can change.'),
          for (final text in analysis.warnings) warning(text),
        ],
      ],
    );
  }

  /// Returns the new commit.
  Future<String> saveDockerfile(
      CheckedCode code, String dockerfile, GitLogin login) async {
    final lines = await askServer(_connection, _root!, saveFileScript(
        code.source, code.branch, code.commit, 'Dockerfile', dockerfile, login));
    return _after(lines, commitMarker)?.trim() ??
        (throw const SshException('The server could not do this.'));
  }

  /// Starts to build. That goes on even if the connection is lost.
  Future<BuildPlan> build(
      BuildOrder order, GitLogin? gitLogin, RegistryLogin login) async {
    final script = buildScript(order, gitLogin, login);
    final plan = (
      name: repositoryName(order.source.address),
      image: order.image,
      version: order.version,
      port: order.port,
      steps: script.steps,
    );
    await _jobs.launch(
        _root!,
        [plan.name, plan.image, plan.version, '${plan.port}', ...plan.steps]
            .join('|'),
        script.text);
    return plan;
  }

  Stream<JobEvent> follow() => _jobs.follow(_root!);

  late final _docker = ServerDocker(_connection);

  /// What already runs, or has stopped, of [image] in any version.
  Future<DeployedImage?> findDeployed(String image) async {
    final reading = await _docker.read();
    final container = reading.containers
        .where((c) => c.image == image && c.publishing != null)
        .firstOrNull;
    return container == null
        ? null
        : (
            name: container.name,
            version: container.version,
            port: container.publishing!.port,
            isPublic: container.publishing!.isPublic,
            isWorking: container.state.isWorking,
          );
  }

  static BuildPlan? _decodePlan(String text) {
    final parts = text.split('|');
    return parts.length < 5
        ? null
        : (
            name: parts[0],
            image: parts[1],
            version: parts[2],
            port: int.tryParse(parts[3]) ?? 0,
            steps: parts.sublist(4),
          );
  }
}
