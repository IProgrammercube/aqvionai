import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Remembers the identity (host key fingerprint) of each server on this
/// device, so that another machine posing as it is noticed.
///
/// Fingerprints are public, so they are kept in the app's settings rather than
/// in secure storage, as SSH programs do with their known_hosts file.
class KnownHosts {
  const KnownHosts();

  static String _key(String host, int port) =>
      'ssh_host_${host.toLowerCase()}:$port';

  /// Null for a server that has not been connected to before.
  Future<String?> fingerprint(String host, int port) async {
    try {
      final settings = await SharedPreferences.getInstance();
      return settings.getString(_key(host, port));
    } catch (e) {
      debugPrint('App settings are unavailable: ${e.runtimeType}');
      return null;
    }
  }

  Future<void> remember(String host, int port, String fingerprint) async {
    try {
      final settings = await SharedPreferences.getInstance();
      await settings.setString(_key(host, port), fingerprint);
    } catch (e) {
      debugPrint('App settings are unavailable: ${e.runtimeType}');
    }
  }
}

final knownHostsProvider = Provider<KnownHosts>((ref) => const KnownHosts());
