import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_key_loader.dart';

part 'terminal_view_model.freezed.dart';

enum TerminalStatus { disconnected, connecting, connected }

enum TerminalLineKind { info, success, error, command, output }

/// [directory] is where a command was run. Null for other lines.
typedef TerminalLine = ({
  TerminalLineKind kind,
  String text,
  String? directory,
});

@freezed
abstract class TerminalState with _$TerminalState {
  const factory TerminalState({
    @Default(<TerminalLine>[]) List<TerminalLine> lines,
    @Default(TerminalStatus.disconnected) TerminalStatus status,

    /// Name of the key that will be used.
    String? keyName,

    /// The connected user and host.
    @Default('') String login,
    @Default('~') String directory,
    @Default(false) bool isRunning,

    /// New identity of a server that has changed, until the user decides.
    String? changedFingerprint,
  }) = _TerminalState;
}

/// Runs commands on a server over SSH. Each command is a separate SSH call, so
/// the current directory is remembered here and applied to the next command.
class TerminalViewModel extends Notifier<TerminalState> {
  static const _home = '~';
  static const _maxLines = 2000;

  /// A plain `cd`, without other commands chained to it.
  static final _changeDirectory = RegExp(r'^cd(\s+[^;&|]*)?$');

  /// `ll` is a shortcut of interactive shells, so it is missing here.
  static final _longList = RegExp(r'^ll(?=\s|$)');

  SshConnection? _connection;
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
      state = state.copyWith(keyName: key.name);
    } on FormatException catch (e) {
      _print(TerminalLineKind.error, e.message);
    }
  }

  /// Pass [trustedFingerprint] once the user has accepted a changed identity.
  Future<void> connect({
    required String host,
    required int port,
    required String username,
    String? trustedFingerprint,
  }) async {
    if (state.status != TerminalStatus.disconnected) return;
    if (_key == null && _savedServerId == null) {
      _print(TerminalLineKind.error, 'Choose a key file first.');
      return;
    }
    state = state.copyWith(
        status: TerminalStatus.connecting, changedFingerprint: null);
    _print(TerminalLineKind.info, 'Connecting to $username@$host...');
    try {
      final key = _savedServerId == null
          ? _key!
          : await ref.read(serverKeyLoaderProvider)(_savedServerId!);
      if (!ref.mounted) return;
      final connection = await ref.read(sshServiceProvider).connect(
            host: host,
            port: port,
            username: username,
            key: key,
            trustedFingerprint: trustedFingerprint,
          );
      if (!ref.mounted) {
        connection.close();
        return;
      }
      _connected(connection, '$username@$host');
    } on HostIdentityChanged catch (e) {
      _connectFailed(e.message);
      if (ref.mounted) {
        state = state.copyWith(changedFingerprint: e.fingerprint);
      }
    } on FormatException catch (e) {
      _connectFailed(e.message);
    } on SshException catch (e) {
      _connectFailed(e.message);
    } on ApiException catch (e) {
      _connectFailed(e.message);
    }
  }

  void _connected(SshConnection connection, String login) {
    _connection = connection;
    state = state.copyWith(
        status: TerminalStatus.connected, login: login, directory: _home);
    _print(TerminalLineKind.success, 'Connected to $login');
    if (connection.firstSeen) {
      _print(TerminalLineKind.info,
          'First connection. Server identity saved: ${connection.fingerprint}');
    }
    connection.done.then((_) {
      if (!ref.mounted || _connection != connection) return;
      _connection = null;
      state = state.copyWith(status: TerminalStatus.disconnected);
      _print(TerminalLineKind.info, 'Disconnected from $login');
    });
  }

  void _connectFailed(String message) {
    if (!ref.mounted) return;
    state = state.copyWith(status: TerminalStatus.disconnected);
    _print(TerminalLineKind.error, message);
  }

  void disconnect() => _connection?.close();

  void clear() => state = state.copyWith(lines: const []);

  /// Stops the running command.
  void stop() => _connection?.stop();

  Future<void> execute(String input) async {
    final command = input.trim();
    final connection = _connection;
    if (command.isEmpty || connection == null || state.isRunning) return;
    if (command == 'clear') return clear();
    if (command == 'exit') return disconnect();

    _print(TerminalLineKind.command, command, directory: state.directory);
    state = state.copyWith(isRunning: true);
    void printError(String line) => _print(TerminalLineKind.error, line);
    try {
      if (_changeDirectory.hasMatch(command)) {
        String? newDirectory;
        await connection.run(
          '$_enterDirectory && $command && pwd',
          onOutput: (line) => newDirectory = line,
          onError: printError,
        );
        if (ref.mounted && newDirectory != null) {
          state = state.copyWith(directory: newDirectory!);
        }
      } else {
        await connection.run(
          '$_enterDirectory && ${command.replaceFirst(_longList, 'ls -l')}',
          onOutput: (line) => _print(TerminalLineKind.output, line),
          onError: printError,
        );
      }
    } catch (e) {
      printError('Command failed: $e');
    } finally {
      if (ref.mounted) state = state.copyWith(isRunning: false);
    }
  }

  /// Quoted, so directory names with spaces or symbols are safe.
  String get _enterDirectory => state.directory == _home
      ? 'cd ~'
      : "cd '${state.directory.replaceAll("'", r"'\''")}'";

  /// Keeps only the latest lines, so long output can't slow the app down.
  void _print(TerminalLineKind kind, String text, {String? directory}) {
    if (!ref.mounted) return;
    final lines = [
      ...state.lines,
      (kind: kind, text: text, directory: directory),
    ];
    state = state.copyWith(
        lines: lines.length > _maxLines
            ? lines.sublist(lines.length - _maxLines)
            : lines);
  }
}

final terminalViewModelProvider =
    NotifierProvider.autoDispose<TerminalViewModel, TerminalState>(
        TerminalViewModel.new);
