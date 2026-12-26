import 'dart:convert';
import 'dart:io';

import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// A private key file. It has no toString, so the key can't end up in logs.
class SshKeyFile {
  const SshKeyFile({required this.name, required this.privateKey});

  final String name;
  final String privateKey;
}

/// Opens SSH connections. View models use this instead of dartssh2 directly.
class SshService {
  const SshService();

  static const _maxKeyBytes = 16384;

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
    final bool encrypted;
    try {
      encrypted = SSHKeyPair.isEncryptedPem(privateKey);
      if (!encrypted) SSHKeyPair.fromPem(privateKey);
    } catch (_) {
      throw const FormatException(
          'This file is not a supported SSH private key.');
    }
    if (encrypted) {
      throw const FormatException(
          'Keys protected by a passphrase are not supported yet.');
    }
    return SshKeyFile(
        name: path.split(RegExp(r'[/\\]')).last, privateKey: privateKey);
  }

  /// Completes once the server has accepted the key.
  Future<SshConnection> connect({
    required String host,
    int port = 22,
    required String username,
    required String keyPath,
  }) async {
    final identities = SSHKeyPair.fromPem(await File(keyPath).readAsString());
    final socket = await SSHSocket.connect(host, port);
    final client =
        SSHClient(socket, username: username, identities: identities);
    try {
      await client.authenticated;
    } catch (_) {
      client.close();
      rethrow;
    }
    return DartSshConnection(client);
  }
}

abstract interface class SshConnection {
  /// Runs one command, reporting each line of output, until it finishes.
  Future<void> run(
    String command, {
    required void Function(String line) onOutput,
    required void Function(String line) onError,
  });

  void close();
}

class DartSshConnection implements SshConnection {
  DartSshConnection(this._client);

  final SSHClient _client;

  @override
  Future<void> run(
    String command, {
    required void Function(String line) onOutput,
    required void Function(String line) onError,
  }) async {
    final session = await _client.execute(command);
    try {
      await Future.wait([
        _lines(session.stdout).forEach(onOutput),
        _lines(session.stderr).forEach(onError),
      ]);
    } finally {
      session.close();
    }
  }

  @override
  void close() => _client.close();

  static Stream<String> _lines(Stream<List<int>> bytes) => bytes
      .transform(const Utf8Decoder(allowMalformed: true))
      .transform(const LineSplitter());
}

final sshServiceProvider = Provider<SshService>((ref) => const SshService());
