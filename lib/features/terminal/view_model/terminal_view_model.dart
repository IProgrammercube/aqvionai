import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:xterm/core.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/manual_connection_check.dart';
import 'package:aqvionai/features/servers/view_model/server_key_loader.dart';

part 'terminal_view_model.freezed.dart';

@freezed
abstract class TerminalState with _$TerminalState {
  const factory TerminalState({
    @Default(ConnectionStatus.disconnected) ConnectionStatus status,

    /// Name of the key that will be used.
    String? keyName,

    /// The user and host last connected to. Empty before the first connection.
    @Default('') String login,

    /// Why the last connection failed or ended.
    ConnectionNotice? notice,

    /// Whether Ctrl applies to the next typed letter.
    @Default(false) bool ctrlArmed,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,
  }) = _TerminalState;
}

/// An interactive shell on a server, as in any SSH program.
class TerminalViewModel extends Notifier<TerminalState> {
  TerminalViewModel(this.tabId);

  final int tabId;

  /// Leaves full-screen, mouse, paste and cursor modes that a program may have
  /// left on when the connection ended.
  static const _resetModes = '\x1b[?1049l\x1b[?1000l\x1b[?1002l\x1b[?1003l'
      '\x1b[?1006l\x1b[?2004l\x1b[?1l\x1b[?25h\x1b[0m\r\n';

  /// Holds the screen contents and turns key presses into terminal input.
  late final terminal = Terminal(
    maxLines: 10000,
    onOutput: _send,
    onResize: (columns, rows, _, _) => _shell?.resize(columns, rows),
  );

  SshConnection? _connection;
  SshShell? _shell;
  SshKeyFile? _key;
  int? _savedServerId;

  @override
  TerminalState build() {
    ref.onDispose(() => _connection?.close());
    return const TerminalState();
  }

  /// Prepares a saved server, whose stored key is fetched when connecting.
  void useSavedServer(SavedServer server) {
    _savedServerId = server.sshKeyName == null ? null : server.id;
    state = state.copyWith(keyName: server.sshKeyName);
  }

  Future<void> pickKeyFile() async {
    final service = ref.read(sshServiceProvider);
    final path = await service.pickKeyFile();
    if (path == null || !ref.mounted) return;
    try {
      final key = await service.readKeyFile(path);
      if (!ref.mounted) return;
      _key = key;
      _savedServerId = null;
      state = state.copyWith(keyName: key.name, notice: null);
    } on FormatException catch (e) {
      _connectFailed(e.message);
    }
  }

  /// Pass [trustedFingerprint] once the user has accepted a changed identity.
  Future<void> connect({
    required String host,
    required int port,
    required String username,
    String? trustedFingerprint,
  }) async {
    if (state.status != ConnectionStatus.disconnected) return;
    if (_key == null && _savedServerId == null) {
      return _connectFailed('Choose a key file first.');
    }
    state = state.copyWith(
      status: ConnectionStatus.connecting,
      notice: null,
      changedFingerprint: null,
    );
    SshConnection? connection;
    try {
      final SshKeyFile key;
      if (_savedServerId case final id?) {
        key = await ref.read(serverKeyLoaderProvider)(id);
      } else {
        await ref.read(manualConnectionCheckProvider)();
        key = _key!;
      }
      if (!ref.mounted) return;
      connection = await ref.read(sshServiceProvider).connect(
            host: host,
            port: port,
            username: username,
            key: key,
            trustedFingerprint: trustedFingerprint,
          );
      final shell = await connection.openShell(
          columns: terminal.viewWidth, rows: terminal.viewHeight);
      if (!ref.mounted) return connection.close();
      _connected(connection, shell, '$username@$host');
    } on HostIdentityChanged catch (e) {
      _connectFailed(e.message);
      if (ref.mounted) {
        state = state.copyWith(changedFingerprint: e.fingerprint);
      }
    } on FormatException catch (e) {
      _connectFailed(e.message);
    } on SshException catch (e) {
      connection?.close();
      _connectFailed(e.message);
    } on ApiException catch (e) {
      _connectFailed(e.message);
    }
  }

  void _connected(SshConnection connection, SshShell shell, String login) {
    _connection = connection;
    _shell = shell;
    if (connection.firstSeen) {
      terminal.write('\x1b[90mFirst connection. Server identity saved: '
          '${connection.fingerprint}\x1b[0m\r\n');
    }
    shell.output.listen(terminal.write, onError: (_) {});
    // The window may have changed size while the shell was starting.
    shell.resize(terminal.viewWidth, terminal.viewHeight);
    state = state.copyWith(status: ConnectionStatus.connected, login: login);
    Future.any([shell.done, connection.done]).then((_) {
      connection.close();
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      _shell = null;
      terminal.write(_resetModes);
      state = state.copyWith(
        status: ConnectionStatus.disconnected,
        ctrlArmed: false,
        notice: (text: 'Disconnected from $login.', isError: false),
      );
    });
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(
      status: ConnectionStatus.disconnected,
      notice: (text: message, isError: true),
    );
  }

  void disconnect() => _connection?.close();

  /// Turns Ctrl on or off for the next letter, for keyboards without that key.
  void toggleCtrl() => state = state.copyWith(ctrlArmed: !state.ctrlArmed);

  void _send(String input) {
    if (ref.mounted && state.ctrlArmed) {
      state = state.copyWith(ctrlArmed: false);
      final letter = input.toLowerCase();
      if (RegExp(r'^[a-z]$').hasMatch(letter)) {
        input = String.fromCharCode(letter.codeUnitAt(0) & 0x1f);
      }
    }
    _shell?.write(input);
  }

  /// Everything in the terminal, including what has scrolled away.
  String get outputText => terminal.buffer.getText().trimRight();

  /// Clears earlier output. Ctrl+L makes the shell draw its prompt again.
  void clear() {
    if (_shell == null) {
      terminal.write('\x1b[2J\x1b[3J\x1b[H');
    } else {
      terminal.write('\x1b[3J');
      _shell!.write('\x0c');
    }
  }
}

/// One terminal per tab, each with its own connection. Closing the tab
/// discards its view model, which closes the connection.
final terminalViewModelProvider = NotifierProvider.autoDispose
    .family<TerminalViewModel, TerminalState, int>(TerminalViewModel.new);
