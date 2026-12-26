import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_key_loader.dart';

/// Connects to a saved server with [key], or else with its stored key. Every
/// failure is an [SshException] with a message for the user. Pass
/// [trustedFingerprint] once the user has accepted a changed identity.
Future<SshConnection> connectToServer(Ref ref, SavedServer server,
    {SshKeyFile? key, String? trustedFingerprint}) async {
  final service = ref.read(sshServiceProvider);
  try {
    return await service.connect(
      host: server.host,
      port: server.port,
      username: server.username,
      key: key ?? await ref.read(serverKeyLoaderProvider)(server.id!),
      trustedFingerprint: trustedFingerprint,
    );
  } on FormatException catch (e) {
    throw SshException(e.message);
  } on ApiException catch (e) {
    throw SshException(e.message);
  }
}
