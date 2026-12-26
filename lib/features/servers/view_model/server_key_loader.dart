import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/data/server_repository.dart';

/// Fetches a saved server's private key for connecting. It is not cached.
/// Throws an ApiException if the key can't be fetched.
final serverKeyLoaderProvider =
    Provider<Future<SshKeyFile> Function(int serverId)>(
        (ref) => ref.watch(serverRepositoryProvider).loadKey);
