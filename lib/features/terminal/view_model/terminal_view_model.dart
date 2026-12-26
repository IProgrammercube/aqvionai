import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';

part 'terminal_view_model.freezed.dart';

@freezed
abstract class TerminalState with _$TerminalState {
  const factory TerminalState({
    @Default(['Aqvion AI Terminal', 'Upload PEM file and connect...'])
    List<String> lines,
    String? keyPath,
    @Default(false) bool isConnecting,
  }) = _TerminalState;
}

/// Runs commands on a server over SSH. Each command is a separate SSH call, so
/// the current directory is remembered here and applied to the next command.
class TerminalViewModel extends Notifier<TerminalState> {
  static const _home = '~';

  /// A plain `cd`, without other commands chained to it.
  static final _changeDirectory = RegExp(r'^cd(\s+[^;&|]*)?$');

  SshConnection? _connection;
  String _directory = _home;
  String _login = '';

  @override
  TerminalState build() {
    ref.onDispose(() => _connection?.close());
    return const TerminalState();
  }

  String get _prompt => '[$_login $_directory]';

  Future<void> pickKeyFile() async {
    final path = await ref.read(sshServiceProvider).pickKeyFile();
    if (!ref.mounted) return;
    if (path == null) {
      _print('❌ No PEM file selected');
      return;
    }
    state = state.copyWith(keyPath: path);
    _print('📂 PEM file selected: $path');
  }

  Future<void> connect(String host, String username) async {
    if (state.isConnecting) return;
    final keyPath = state.keyPath;
    if (host.isEmpty || username.isEmpty || keyPath == null) {
      _print('❌ Missing host/user/pem file');
      return;
    }
    state = state.copyWith(isConnecting: true);
    try {
      final connection = await ref
          .read(sshServiceProvider)
          .connect(host: host, username: username, keyPath: keyPath);
      if (!ref.mounted) {
        connection.close();
        return;
      }
      _connection?.close();
      _connection = connection;
      _directory = _home;
      _login = '$username@$host';
      _print('✅ Connected to $_login');
      _print(_prompt);
    } catch (e) {
      _print('❌ Connection failed: $e');
    } finally {
      if (ref.mounted) state = state.copyWith(isConnecting: false);
    }
  }

  Future<void> execute(String input) async {
    final command = input.trim();
    if (command.isEmpty) return;
    final connection = _connection;
    if (connection == null) {
      _print('❌ Not connected');
      return;
    }
    if (command == 'clear') {
      state = state.copyWith(lines: [_prompt]);
      return;
    }

    _print('\$ $command');
    try {
      if (_changeDirectory.hasMatch(command)) {
        String? newDirectory;
        await connection.run(
          '$_enterDirectory && $command && pwd',
          onOutput: (line) => newDirectory = line,
          onError: (line) => _print('❌ $line'),
        );
        _directory = newDirectory ?? _directory;
      } else {
        await connection.run(
          '$_enterDirectory && $command',
          onOutput: _print,
          onError: (line) => _print('❌ $line'),
        );
      }
    } catch (e) {
      _print('❌ Command failed: $e');
    }
    _print(_prompt);
  }

  /// Quoted, so directory names with spaces or symbols are safe.
  String get _enterDirectory => _directory == _home
      ? 'cd ~'
      : "cd '${_directory.replaceAll("'", r"'\''")}'";

  void _print(String line) {
    if (ref.mounted) state = state.copyWith(lines: [...state.lines, line]);
  }
}

final terminalViewModelProvider =
    NotifierProvider.autoDispose<TerminalViewModel, TerminalState>(
        TerminalViewModel.new);
