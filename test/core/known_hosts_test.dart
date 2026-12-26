import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:aqvionai/core/ssh/known_hosts.dart';

void main() {
  test('remembers each server and port separately', () async {
    SharedPreferences.setMockInitialValues({});
    const hosts = KnownHosts();
    expect(await hosts.fingerprint('example.com', 22), isNull);
    await hosts.remember('Example.com', 22, 'SHA256:one');
    expect(await hosts.fingerprint('example.com', 22), 'SHA256:one');
    expect(await hosts.fingerprint('example.com', 2222), isNull);
  });
}
