import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/known_hosts.dart';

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
        await SSHSocket.connect(host, port, timeout: _timeout),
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

  /// Runs one command, reporting each line of output, until it finishes or is
  /// stopped.
  Future<void> run(
    String command, {
    required void Function(String line) onOutput,
    required void Function(String line) onError,
  });

  /// Stops the running command, if there is one.
  void stop();

  void close();
}

class DartSshConnection implements SshConnection {
  DartSshConnection(this._client,
      {required this.fingerprint, required this.firstSeen});

  final SSHClient _client;
  Completer<void>? _stopped;

  @override
  final String fingerprint;

  @override
  final bool firstSeen;

  @override
  Future<void> get done => _client.done.catchError((_) {});

  @override
  Future<void> run(
    String command, {
    required void Function(String line) onOutput,
    required void Function(String line) onError,
  }) async {
    final stopped = _stopped = Completer<void>();
    final session = await _client.execute(command);
    void Function(String) unlessStopped(void Function(String) report) =>
        (line) {
          if (!stopped.isCompleted) report(line);
        };
    try {
      await Future.any([
        Future.wait([
          sshLines(session.stdout).forEach(unlessStopped(onOutput)),
          sshLines(session.stderr).forEach(unlessStopped(onError)),
        ]),
        stopped.future,
      ]);
      if (stopped.isCompleted) session.kill(SSHSignal.INT);
    } finally {
      session.close();
    }
  }

  @override
  void stop() {
    final stopped = _stopped;
    if (stopped != null && !stopped.isCompleted) stopped.complete();
  }

  @override
  void close() => _client.close();
}

/// Decodes command output into lines. Uses `bind` because dartssh2 sends a
/// `Stream<Uint8List>`, on which `transform` with a UTF-8 decoder fails.
@visibleForTesting
Stream<String> sshLines(Stream<List<int>> bytes) => const LineSplitter()
    .bind(const Utf8Decoder(allowMalformed: true).bind(bytes));

final sshServiceProvider =
    Provider<SshService>((ref) => SshService(ref.watch(knownHostsProvider)));
