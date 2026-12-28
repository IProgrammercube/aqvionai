import 'dart:convert';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/services/data/log_parser.dart';
import 'package:aqvionai/features/services/model/server_service.dart';

/// The services and logs of a connected server that uses systemd, as nearly
/// every Linux server does. Methods throw an [SshException] with a message for
/// the user if they fail.
class ServerServices {
  ServerServices(this._connection);

  /// Lines shown when a log is opened.
  static const _firstLines = 1000;

  final SshConnection _connection;
  _Access? _access;

  /// Whether the signed-in user may start and stop services.
  bool get canControl => _access == _Access.root || _access == _Access.sudo;

  static const _accessScript = r'''
[ -d /run/systemd/system ] || exit 9
if [ "$(id -u)" = 0 ]; then echo root
elif sudo -n sh -c true 2>/dev/null; then echo sudo
else echo user; fi
''';

  static const _listScript = r'''
echo "@uptime"; cat /proc/uptime
echo "@units"; systemctl list-units --type=service --all --full --plain --no-legend --no-pager
echo "@files"; systemctl list-unit-files --type=service --full --no-legend --no-pager
echo "@times"; systemctl show --all --no-pager -p Id -p ActiveEnterTimestampMonotonic "*.service"
''';

  Future<List<ServerService>> read() async {
    if (_access == null) {
      final result =
          await _connection.run('sh -c ${shellQuote(_accessScript)}');
      _access = _Access.values.asNameMap()[result.output.trim()];
      if (_access == null) {
        throw const SshException(
            'This server does not use systemd, so its services can\'t be '
            'shown.');
      }
    }
    final result = await _connection
        .run('LC_ALL=C sh -c ${shellQuote(_listScript)} 2>/dev/null');
    return _parse(result.output);
  }

  static List<ServerService> _parse(String output) {
    final sections = <String, List<String>>{};
    var lines = <String>[];
    for (final line in const LineSplitter().convert(output)) {
      if (line.startsWith('@')) {
        sections[line.substring(1)] = lines = [];
      } else if (line.trim().isNotEmpty) {
        lines.add(line.trim());
      }
    }
    final uptime = double.tryParse(
        sections['uptime']?.firstOrNull?.split(' ').first ?? '');
    final started = _startTimes(sections['times'] ?? const []);
    final files = {
      for (final line in sections['files'] ?? const <String>[])
        if (line.split(RegExp(r'\s+')) case [final unit, final state, ...])
          unit: state,
    };

    final services = <String, ServerService>{};
    void add(String unit, String description, ServiceStatus status) {
      if (!unit.endsWith(_suffix)) return;
      final name = unit.substring(0, unit.length - _suffix.length);
      final start = started[unit] ?? 0;
      services[unit] = (
        name: name,
        description: description,
        status: status,
        runningFor:
            status == ServiceStatus.running && start > 0 && uptime != null
                ? Duration(
                    microseconds: (uptime * 1000000 - start)
                        .clamp(0, double.infinity)
                        .round())
                : null,
        startsWithServer: switch (files[unit]) {
          'enabled' => true,
          'disabled' => false,
          _ => null,
        },
        isProtected: _protected.hasMatch(name),
      );
    }

    for (final line in sections['units'] ?? const <String>[]) {
      // Older versions put a dot in front of failed services.
      final words =
          line.replaceFirst(RegExp(r'^[●○×↻*]\s*'), '').split(RegExp(r'\s+'));
      if (words.length < 4 || words[1] != 'loaded') continue;
      add(words[0], words.skip(4).join(' '), _status(words[2], words[3]));
    }
    // The list above leaves out services that have not been used since the
    // server started, such as one that was just installed.
    for (final MapEntry(key: unit, value: state) in files.entries) {
      if (services.containsKey(unit) || unit.endsWith('@$_suffix')) continue;
      if (state == 'enabled' || state == 'disabled') {
        add(unit, '', ServiceStatus.stopped);
      }
    }
    return services.values.toList()
      ..sort((a, b) {
        final order = a.status.index.compareTo(b.status.index);
        return order != 0
            ? order
            : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
  }

  static const _suffix = '.service';

  /// Microseconds between the start of the server and of each service.
  static Map<String, int> _startTimes(List<String> lines) {
    final times = <String, int>{};
    String? unit;
    int? time;
    for (final line in lines) {
      final equals = line.indexOf('=');
      if (equals < 0) continue;
      final value = line.substring(equals + 1);
      // The two come in any order.
      line.startsWith('Id=') ? unit = value : time = int.tryParse(value) ?? 0;
      if (unit != null && time != null) {
        times[unit] = time;
        unit = time = null;
      }
    }
    return times;
  }

  static ServiceStatus _status(String active, String sub) => switch (active) {
        // It keeps ending, and the server keeps starting it again.
        'failed' => ServiceStatus.failed,
        'activating' when sub == 'auto-restart' => ServiceStatus.failed,
        'active' when sub == 'exited' => ServiceStatus.finished,
        'active' => ServiceStatus.running,
        'inactive' => ServiceStatus.stopped,
        _ => ServiceStatus.changing,
      };

  /// What the connection, the network, the firewall and the system itself
  /// depend on.
  static final _protected = RegExp(
      r'^(sshd?|dbus|dbus-broker|NetworkManager|network|networking|dhcpcd|'
      r'wpa_supplicant|firewalld|ufw|iptables|ip6tables|nftables|'
      r'netfilter-persistent|rescue|emergency)$'
      r'|^(sshd?@|systemd-|user@|user-runtime-dir@|getty@|serial-getty@|'
      r'cloud-|initrd-|netplan-)');

  /// Completes when the server has done it or given up. Returns whether it
  /// worked.
  Future<bool> control(ServerService service, ServiceAction action) async {
    if (service.isProtected) {
      throw SshException('${service.name} keeps the server reachable, so the '
          'app does not change it.');
    }
    // A service with a mistake often ends just after it was started.
    final unit = shellQuote('${service.name}$_suffix');
    final result = await _connection.run(_asRoot(
        'systemctl --no-ask-password ${action.name} -- $unit || exit 20; '
        'sleep 1'));
    return switch (result.exitCode) {
      0 => true,
      20 => false,
      _ => throw const SshException(
          'The server did not allow this. Your user needs sudo without a '
          'password.'),
    };
  }

  String _asRoot(String script) =>
      '${_access == _Access.sudo ? 'sudo -n ' : ''}sh -c ${shellQuote(script)}';

  /// The log files that common programs write besides the server's own log.
  static const _logFiles = {
    'nginx': ['/var/log/nginx/error.log', '/var/log/nginx/access.log'],
    'apache2': ['/var/log/apache2/error.log', '/var/log/apache2/access.log'],
    'httpd': ['/var/log/httpd/error_log', '/var/log/httpd/access_log'],
    'mysql': ['/var/log/mysql/error.log', '/var/log/mysqld.log'],
    'mysqld': ['/var/log/mysqld.log', '/var/log/mysql/error.log'],
    'mariadb': ['/var/log/mariadb/mariadb.log', '/var/log/mysql/error.log'],
    'redis': ['/var/log/redis/redis.log'],
    'redis-server': ['/var/log/redis/redis-server.log'],
  };

  /// Those of [service] that exist and can be read.
  Future<List<String>> logFiles(String service) async {
    final files = _logFiles[service];
    if (files == null) return const [];
    final result = await _connection.run(_asRoot(
        'for f in ${files.map(shellQuote).join(' ')}; do '
        r'[ -r "$f" ] && echo "$f"; done; true'));
    return const LineSplitter().convert(result.output);
  }

  /// Shows the latest lines of a log, then each new one until it is stopped.
  /// Without a [service], it is the log of the whole server; with a [file],
  /// that file.
  Future<LiveLog> follow({String? service, String? file}) async {
    final command = file == null
        ? 'journalctl ${_unit(service)}-n $_firstLines -f -a -o json --no-pager'
        : 'tail -n $_firstLines -F -- ${shellQuote(file)}';
    // The user may not stop a program that runs with sudo. This one stops
    // itself when the connection to it closes, which ends the input of `cat`.
    final process = await _connection.start(_asRoot(
        '$command 2>/dev/null & log=\$!; cat >/dev/null; kill \$log'));
    return LiveLog(process, file == null ? parseJournalLine : parseFileLine);
  }

  static String _unit(String? service) =>
      service == null ? '' : '-u ${shellQuote('$service$_suffix')} ';

  /// Sends a whole log as text.
  Future<SshProcess> export(
          {String? service, String? file, required LogPeriod period}) =>
      _connection.start(_asRoot(file == null
          ? 'journalctl ${_unit(service)}'
              '${period.since == null ? '' : '--since=${period.since} '}'
              '-a -o short-iso --no-pager'
          : 'cat -- ${shellQuote(file)}'));
}

class LiveLog {
  LiveLog(this._process, this._parse);

  final SshProcess _process;
  final LogLine? Function(String line) _parse;

  Stream<LogLine> get lines => const Utf8Decoder(allowMalformed: true)
      .bind(_process.output)
      .transform(const LineSplitter())
      .map(_parse)
      .where((line) => line != null)
      .cast();

  void stop() => _process.stop();
}

enum _Access { root, sudo, user }
