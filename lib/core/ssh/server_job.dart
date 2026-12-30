import 'package:aqvionai/core/ssh/root_shell.dart';
import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';

/// What a script writes to say which step begins, why it stops, and something
/// to tell the user at the end, as `title|text`.
const stepMarker = '@@step ';
const problemMarker = '@@problem ';
const resultMarker = '@@result ';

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

/// Runs scripts with all rights that continue even if the connection is lost,
/// one at a time in each folder. Methods throw an [SshException] with a message
/// for the user if they fail.
class ServerJobs {
  ServerJobs(this._connection, String name,
      {required this.busyMessage, required this.failMessage})
      : _folder = '/run/$name';

  final SshConnection _connection;
  final String busyMessage;
  final String failMessage;

  /// Only root can write here, and it is emptied when the server restarts.
  final String _folder;

  static const _endMarker = '@@exit ';
  static const _busyCode = 30;

  /// True in [_folder] until the job has written how it ended.
  static const _isRunning = '{ [ -f pid ] && kill -0 "\$(cat pid)" 2>/dev/null '
      '&& ! tail -n 1 log | grep -q "^$_endMarker"; }';

  /// Prints `job=` and what [launch] was told, if a job is running.
  String get reportScript => 'if cd $_folder 2>/dev/null && $_isRunning; '
      'then echo "job=\$(cat meta)"; fi';

  /// Starts [script] on the server. [about] describes it for someone who
  /// connects later. Follow it with [follow].
  Future<void> launch(RootShell root, String about, String script) async {
    final launcher = '''
umask 077
mkdir -p $_folder && cd $_folder || exit 1
if $_isRunning; then exit $_busyCode; fi
rm -f pid
cat > script
printf '%s' ${shellQuote(about)} > meta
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
    final result = await _connection.run(root.wrap(launcher), input: script);
    if (result.exitCode == _busyCode) throw SshException(busyMessage);
    if (result.exitCode != 0) throw SshException(failMessage);
  }

  /// Reports the job from its beginning. Ends without a [JobEnd] if the
  /// connection is lost or the server stopped the job.
  Stream<JobEvent> follow(RootShell root) async* {
    final process = await _connection.start(root.wrap(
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
}
