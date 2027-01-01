import 'dart:convert';

import 'package:aqvionai/core/ssh/root_shell.dart';
import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/build/data/build_scripts.dart';
import 'package:aqvionai/features/build/data/server_build.dart';
import 'package:aqvionai/features/build/data/stack_analysis.dart';
import 'package:aqvionai/features/build/data/stack_scripts.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';

/// Builds and runs groups of services on a connected server. Methods throw an
/// [SshException] with a message for the user if they fail.
class ServerStack {
  ServerStack(this._connection);

  final SshConnection _connection;
  RootShell? _root;

  late final _jobs = ServerJobs(_connection, 'aqvion-stack',
      busyMessage: 'Another group is still being built on this server.',
      failMessage: 'The server did not start to build.');

  static final _checkScript = '''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
if ! docker --version 2>/dev/null | grep -q '^Docker version'; then echo "@issue dockerMissing"
elif ! docker info >/dev/null 2>&1; then echo "@issue dockerStopped"
elif ! command -v git >/dev/null; then echo "@issue gitMissing"
elif ! DOCKER_CONFIG=/var/empty docker compose version >/dev/null 2>&1; then echo "@issue composeMissing"
else
$readGroupsScript
fi
''';

  /// What is missing, the groups that are there, and what is being built.
  Future<({StackIssue? issue, List<StackGroup> groups, StackPlan? building})>
      checkServer() async {
    final root = _root ??= await RootShell.of(_connection);
    if (!root.isAllowed) {
      return (issue: StackIssue.rights, groups: const <StackGroup>[], building: null);
    }
    final result = await _connection
        .run(root.wrap('$_checkScript${_jobs.reportScript}\ntrue'));
    StackIssue? issue;
    StackPlan? building;
    final groups = <StackGroup>[];
    for (final line in const LineSplitter().convert(result.output)) {
      if (line.startsWith('@issue ')) {
        issue = StackIssue.values.asNameMap()[line.substring(7).trim()];
      } else if (line.startsWith('@group ')) {
        groups.add((name: line.substring(7).trim(), members: []));
      } else if (line.startsWith('@member ') && groups.isNotEmpty) {
        if (_member(line.substring(8)) case final member?) {
          groups.last.members.add(member);
        }
      } else if (line.startsWith('job=')) {
        building = _decodePlan(line.substring(4));
      }
    }
    return (issue: issue, groups: groups, building: building);
  }

  static GroupMember? _member(String line) {
    final parts = line.split('|');
    if (parts.length < 5) return null;
    final image = parts[1];
    final colon = image.lastIndexOf(':');
    final hasVersion = colon > image.lastIndexOf('/');
    return (
      service: parts[0],
      image: hasVersion ? image.substring(0, colon) : image,
      version: hasVersion ? image.substring(colon + 1) : '',
      isRunning: parts[2] == 'running',
      status: cleanServerText(parts[3]),
      port: int.tryParse(
          RegExp(r':(\d+)->').firstMatch(parts[4])?.group(1) ?? ''),
      isPublic: !parts[4].startsWith('127.'),
    );
  }

  /// Fetches the code, looks at each service and removes it from the server
  /// again.
  Future<CheckedStack> checkCode(StackSource source, GitLogin? login) async {
    final lines = await askServer(
        _connection, _root!, checkStackScript(source, login));
    String? commit;
    var branch = source.branch;
    var hasComposeFile = false;
    final secrets = <String>[];
    final found =
        <({String folder, List<String> files, Map<String, String> contents})>[];
    for (final line in lines) {
      String after(String marker) => line.substring(marker.length);
      if (line.startsWith(commitMarker)) {
        commit = after(commitMarker).trim();
      } else if (line.startsWith(branchMarker)) {
        branch = after(branchMarker).trim();
      } else if (line == composeMarker) {
        hasComposeFile = true;
      } else if (line.startsWith(secretMarker)) {
        secrets.add(cleanServerText(after(secretMarker)));
      } else if (line.startsWith(serviceMarker)) {
        found.add((folder: after(serviceMarker), files: [], contents: {}));
      } else if (found.isEmpty) {
        continue;
      } else if (line.startsWith(fileMarker)) {
        found.last.files.add(after(fileMarker));
      } else if (line.startsWith(contentMarker)) {
        final bar = line.lastIndexOf('|');
        found.last.contents[line.substring(contentMarker.length, bar)] = utf8
            .decode(base64.decode(line.substring(bar + 1)),
                allowMalformed: true);
      }
    }
    if (commit == null || found.length != source.services.length) {
      throw const SshException('The server could not do this.');
    }
    final folders = <String>{};
    for (final (:folder, files: _, contents: _) in found) {
      if (!folders.add(folder)) {
        throw SshException('Two services would use the folder $folder. Enter '
            'the folder of each one.');
      }
    }
    return (
      source: source,
      commit: commit,
      branch: branch,
      secrets: secrets,
      hasComposeFile: hasComposeFile,
      services: [
        for (final (i, (:folder, :files, :contents)) in found.indexed)
          analyseService((name: source.services[i].name, folder: folder),
              files, contents),
      ],
    );
  }

  /// Puts the Compose file into the repository. Returns [code] as it is then.
  Future<CheckedStack> saveComposeFile(
      CheckedStack code, String file, GitLogin login) async {
    final lines = await askServer(
        _connection,
        _root!,
        saveFileScript(codeOf(code.source), code.branch, code.commit,
            composeFileName, file, login,
            replaces: code.hasComposeFile));
    final commit =
        lines.where((line) => line.startsWith(commitMarker)).firstOrNull;
    if (commit == null) {
      throw const SshException('The server could not do this.');
    }
    return (
      source: code.source,
      commit: commit.substring(commitMarker.length).trim(),
      branch: code.branch,
      services: code.services,
      secrets: code.secrets,
      hasComposeFile: true,
    );
  }

  /// Starts to build or deploy. That goes on even if the connection is lost.
  Future<StackPlan> run(StackOrder order, String host, GitLogin? gitLogin,
      RegistryLogin login) async {
    final script = stackScript(order, host, gitLogin, login);
    final plan = (
      name: order.name,
      isBuilt: order.built.isNotEmpty,
      isDeployed: order.isDeployed,
      steps: script.steps,
    );
    await _jobs.launch(
        _root!,
        [
          plan.name,
          plan.isBuilt ? 'build' : '',
          plan.isDeployed ? 'deploy' : '',
          ...plan.steps,
        ].join('|'),
        script.text);
    return plan;
  }

  Stream<JobEvent> follow() => _jobs.follow(_root!);

  static StackPlan? _decodePlan(String text) {
    final parts = text.split('|');
    return parts.length < 4
        ? null
        : (
            name: parts[0],
            isBuilt: parts[1].isNotEmpty,
            isDeployed: parts[2].isNotEmpty,
            steps: parts.sublist(3),
          );
  }

  Future<void> control(String group, GroupAction action,
      {bool deletesData = false}) async {
    final result = await _connection.run(
        _root!.wrap(
            controlGroupScript(group, action, deletesData: deletesData)),
        timeout: const Duration(minutes: 6));
    if (result.exitCode == 0) return;
    final said = cleanServerText(result.errors.trim().split('\n').last);
    throw SshException(
        said.isEmpty ? 'Docker did not do this.' : 'Docker says: $said');
  }
}
