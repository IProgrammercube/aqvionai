import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/direct_socket.dart';
import 'package:aqvionai/core/ssh/known_hosts.dart';
import 'package:aqvionai/core/ssh/remote_files.dart';
import 'package:aqvionai/core/ssh/sftp_files.dart';

/// A private key file. It has no toString, so the key can't end up in logs.
class SshKeyFile {
  const SshKeyFile({required this.name, required this.privateKey});

  factory SshKeyFile.fromJson(Map<String, dynamic> json) => SshKeyFile(
        name: json['name'] as String,
        privateKey: json['privateKey'] as String,
      );

  final String name;
  final String privateKey;
}

/// A connection problem with a message that can be shown to the user.
class SshException implements Exception {
  const SshException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// The server's identity differs from the one seen before.
class HostIdentityChanged extends SshException {
  const HostIdentityChanged(this.fingerprint)
      : super("The server's identity has changed, so the connection was "
            'stopped.');

  /// The new identity.
  final String fingerprint;
}

/// Opens SSH connections. View models use this instead of dartssh2 directly.
class SshService {
  const SshService(this._knownHosts);

  static const _maxKeyBytes = 16384;
  static const _timeout = Duration(seconds: 15);

  final KnownHosts _knownHosts;

  /// Lets the user choose a private key file. Returns null if they cancel.
  Future<String?> pickKeyFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pem', 'key'],
    );
    return file?.path;
  }

  /// Reads a key file. Throws a [FormatException] with a message for the user
  /// if it can't be used.
  Future<SshKeyFile> readKeyFile(String path) async {
    final String privateKey;
    try {
      final file = File(path);
      if (await file.length() > _maxKeyBytes) {
        throw const FormatException('This file is too large to be an SSH key.');
      }
      privateKey = await file.readAsString();
    } on FileSystemException {
      throw const FormatException(
          "The key file can't be read. Choose it again.");
    }
    _parseKey(privateKey);
    return SshKeyFile(
        name: path.split(RegExp(r'[/\\]')).last, privateKey: privateKey);
  }

  static List<SSHKeyPair> _parseKey(String privateKey) {
    final bool encrypted;
    try {
      encrypted = SSHKeyPair.isEncryptedPem(privateKey);
      if (!encrypted) return SSHKeyPair.fromPem(privateKey);
    } catch (_) {
      throw const FormatException(
          'This file is not a supported SSH private key.');
    }
    throw const FormatException(
        'Keys protected by a passphrase are not supported yet.');
  }

  /// Completes once the server has accepted the key.
  ///
  /// The server's identity is remembered on the first connection. Throws
  /// [HostIdentityChanged] if it differs later, unless it is the
  /// [trustedFingerprint] the user has accepted. Other problems are a
  /// [FormatException] for the key or an [SshException].
  Future<SshConnection> connect({
    required String host,
    int port = 22,
    required String username,
    required SshKeyFile key,
    String? trustedFingerprint,
  }) async {
    final identities = _parseKey(key.privateKey);
    final known = await _knownHosts.fingerprint(host, port);
    final expected = trustedFingerprint ?? known;
    String? actual;

    SSHClient? client;
    try {
      client = SSHClient(
        await DirectSocket.connect(host, port, timeout: _timeout),
        username: username,
        identities: identities,
        handshakeTimeout: _timeout,
        authTimeout: _timeout,
        onVerifyHostKey: (_, fingerprint) {
          actual = utf8.decode(fingerprint);
          return expected == null || expected == actual;
        },
      );
      // The connection's owner is told through SshConnection.done instead.
      client.done.ignore();
      await client.authenticated;
    } catch (e) {
      client?.close();
      final seen = actual;
      if (seen != null && expected != null && seen != expected) {
        throw HostIdentityChanged(seen);
      }
      throw SshException(switch (e) {
        SSHAuthError() => 'The server did not accept this key for the user '
            '"$username". Check the username and the key.',
        _ => "Can't connect to $host on port $port. Check that the address is "
            'right, the server is running and its firewall allows SSH.',
      });
    }
    if (actual != null && actual != known) {
      await _knownHosts.remember(host, port, actual!);
    }
    return DartSshConnection(client,
        fingerprint: actual ?? '', firstSeen: known == null);
  }
}

abstract interface class SshConnection {
  /// The server's identity, as `SHA256:...`.
  String get fingerprint;

  /// Whether this is the first connection to this server from this device.
  bool get firstSeen;

  /// Completes when the connection ends for any reason.
  Future<void> get done;

  /// Starts the user's shell in a terminal of the given size, so that
  /// full-screen programs and password prompts work.
  Future<SshShell> openShell({required int columns, required int rows});

  /// Starts one command without a terminal. Quote parts of it that come from
  /// the user or the server with [shellQuote].
  Future<SshProcess> start(String command);

  /// Runs a command to its end, or stops it after [timeout]. [input] is what
  /// the command reads.
  Future<SshResult> run(String command,
      {String input = '', Duration timeout = const Duration(minutes: 2)});

  Future<RemoteFiles> openFiles();

  void close();
}

/// Makes [text] a single, harmless word of a shell command.
String shellQuote(String text) => "'${text.replaceAll("'", r"'\''")}'";

/// [exitCode] is null if the command was stopped.
typedef SshResult = ({int? exitCode, String output, String errors});

abstract interface class SshProcess {
  /// Must be listened to. Pausing it pauses the command.
  Stream<Uint8List> get output;

  /// Completes when the command ends, without the output.
  Future<SshResult> get result;

  void stop();
}

abstract interface class SshShell {
  /// Text and control codes to show in the terminal.
  Stream<String> get output;

  /// Completes when the shell ends, for example after `exit`.
  Future<void> get done;

  /// Sends what the user types.
  void write(String input);

  void resize(int columns, int rows);
}

class DartSshConnection implements SshConnection {
  DartSshConnection(this._client,
      {required this.fingerprint, required this.firstSeen});

  final SSHClient _client;

  @override
  final String fingerprint;

  @override
  final bool firstSeen;

  @override
  Future<void> get done => _client.done.catchError((_) {});

  @override
  Future<SshShell> openShell({required int columns, required int rows}) async {
    try {
      return DartSshShell(await _client.shell(
          pty: SSHPtyConfig(width: columns, height: rows)));
    } catch (_) {
      throw const SshException('The server did not open a terminal session.');
    }
  }

  @override
  Future<SshProcess> start(String command) async {
    try {
      return DartSshProcess(await _client.execute(command));
    } catch (_) {
      throw const SshException('The connection to the server was lost.');
    }
  }

  @override
  Future<SshResult> run(String command,
      {String input = '',
      Duration timeout = const Duration(minutes: 2)}) async {
    final process = await start(command) as DartSshProcess;
    try {
      return await () async {
        process.send(input);
        final output = await sshText(process.output).join();
        final result = await process.result;
        if (result.exitCode == null) {
          throw const SshException(
              'The server stopped before it had answered.');
        }
        return (
          exitCode: result.exitCode,
          output: output,
          errors: result.errors,
        );
      }()
          .timeout(timeout);
    } on TimeoutException {
      throw const SshException('The server took too long to answer.');
    } finally {
      process.stop();
    }
  }

  @override
  Future<RemoteFiles> openFiles() async {
    try {
      return SftpFiles(await _client.sftp(), done);
    } catch (_) {
      throw const SshException(
          'This server does not offer file access (SFTP).');
    }
  }

  @override
  void close() => _client.close();
}

class DartSshProcess implements SshProcess {
  DartSshProcess(this._session) {
    _errors = sshText(_session.stderr).join().catchError((_) => '');
  }

  final SSHSession _session;
  late final Future<String> _errors;

  @override
  Stream<Uint8List> get output => _session.stdout;

  @override
  Future<SshResult> get result async {
    final exitCode = await _session.waitForExit();
    return (exitCode: exitCode, output: '', errors: await _errors);
  }

  /// Sends everything the command reads, then ends its input.
  void send(String input) {
    if (input.isNotEmpty) _session.write(utf8.encode(input));
    _session.stdin.close();
  }

  @override
  void stop() {
    try {
      // Closing alone leaves the command running on the server.
      if (_session.exitCode == null) _session.kill(SSHSignal.TERM);
      _session.close();
    } on SSHError {
      // The connection is already closed.
    }
  }
}

class DartSshShell implements SshShell {
  DartSshShell(this._session) {
    // A terminal session sends everything as normal output.
    _session.stderr.drain<void>().ignore();
  }

  final SSHSession _session;

  @override
  Stream<String> get output => sshText(_session.stdout);

  @override
  Future<void> get done => _session.done.catchError((_) {});

  @override
  void write(String input) => _session.write(utf8.encode(input));

  @override
  void resize(int columns, int rows) => _session.resizeTerminal(columns, rows);
}

/// Decodes output, including characters split between packets. Uses `bind`
/// because dartssh2 sends a `Stream<Uint8List>`, on which `transform` with a
/// UTF-8 decoder fails.
@visibleForTesting
Stream<String> sshText(Stream<List<int>> bytes) =>
    const Utf8Decoder(allowMalformed: true).bind(bytes);

final sshServiceProvider =
    Provider<SshService>((ref) => SshService(ref.watch(knownHostsProvider)));
