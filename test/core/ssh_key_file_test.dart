import 'dart:io';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/known_hosts.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';

void main() {
  const service = SshService(KnownHosts(FlutterSecureStorage()));
  late Directory folder;
  setUp(() => folder = Directory.systemTemp.createTempSync('ssh_key_test'));
  tearDown(() => folder.deleteSync(recursive: true));

  Future<SshKeyFile> read(String content) {
    final file = File('${folder.path}/server.pem')..writeAsStringSync(content);
    return service.readKeyFile(file.path);
  }

  Matcher failsWith(String text) => throwsA(isA<FormatException>()
      .having((e) => e.message, 'message', contains(text)));

  // Keys are made by ssh-keygen for the test and deleted afterwards.
  Future<String> newKey(String type, String passphrase) async {
    final path = '${folder.path}/$type${passphrase.length}';
    final result = await Process.run('ssh-keygen',
        ['-q', '-t', type, '-m', 'PEM', '-N', passphrase, '-f', path]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return File(path).readAsStringSync();
  }

  test('reads RSA (as AWS makes them) and Ed25519 keys unchanged', () async {
    for (final type in ['rsa', 'ed25519']) {
      final key = await newKey(type, '');
      final file = await read(key);
      expect(file.name, 'server.pem');
      expect(file.privateKey, key);
    }
  });

  test('explains why a file cannot be used', () async {
    await expectLater(read('hello'), failsWith('not a supported'));
    await expectLater(read('x' * 20000), failsWith('too large'));
    await expectLater(service.readKeyFile('${folder.path}/none'),
        failsWith("can't be read"));
    await expectLater(
        read(await newKey('rsa', 'secret1')), failsWith('passphrase'));
  });
}
