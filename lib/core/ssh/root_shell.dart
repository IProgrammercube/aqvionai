import 'package:aqvionai/core/ssh/ssh_service.dart';

/// Runs commands with all rights, if the signed-in user may.
class RootShell {
  const RootShell._(this._access);

  final _Access _access;

  /// Whether the user is root or has `sudo` without a password.
  bool get isAllowed => _access != _Access.user;

  static const _script = r'''
if [ "$(id -u)" = 0 ]; then echo root
elif sudo -n sh -c true 2>/dev/null; then echo sudo
else echo user; fi
''';

  static Future<RootShell> of(SshConnection connection) async {
    final result = await connection.run('sh -c ${shellQuote(_script)}');
    return RootShell._(
        _Access.values.asNameMap()[result.output.trim()] ?? _Access.user);
  }

  /// The command that runs [script], with the rights of the user if they have
  /// no others.
  String wrap(String script) =>
      '${_access == _Access.sudo ? 'sudo -n ' : ''}sh -c ${shellQuote(script)}';
}

enum _Access { root, sudo, user }
