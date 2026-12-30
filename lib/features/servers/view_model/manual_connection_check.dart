import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/view_model/plan_check.dart';
import 'package:aqvionai/features/servers/data/server_repository.dart';

/// Throws an ApiException if the user may not connect to a server entered by
/// hand: the plan has ended, or no admin has approved access to any server yet.
final manualConnectionCheckProvider =
    Provider<Future<void> Function()>((ref) => () async {
          final account = await ref.read(planCheckProvider)();
          if (account.canManageServers) return;
          final servers = await ref.read(serverRepositoryProvider).list();
          if (!servers.any((server) => server.canConnect)) {
            throw const ApiException('An admin has to approve your access to a '
                'server before you can connect.');
          }
        });
