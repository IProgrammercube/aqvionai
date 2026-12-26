import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'package:aqvionai/core/storage/secure_storage.dart';

/// Remembers the identity (host key fingerprint) of each server on this
/// device, so that another machine posing as it is noticed.
class KnownHosts {
  const KnownHosts(this._storage);

  final FlutterSecureStorage _storage;

  static String _key(String host, int port) =>
      'ssh_host_${host.toLowerCase()}:$port';

  /// Null for a server that has not been connected to before.
  Future<String?> fingerprint(String host, int port) async {
    try {
      return await _storage.read(key: _key(host, port));
    } catch (e) {
      debugPrint('Secure storage is unavailable: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> remember(String host, int port, String fingerprint) async {
    try {
      await _storage.write(key: _key(host, port), value: fingerprint);
    } catch (e) {
      debugPrint('Secure storage is unavailable: ${e.runtimeType}');
    }
  }
}

final knownHostsProvider =
    Provider<KnownHosts>((ref) => KnownHosts(ref.watch(secureStorageProvider)));
