import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/data/servers_api.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

class ServerRepository {
  ServerRepository(this._api);

  final ServersApi _api;

  Future<List<SavedServer>> list() => guardApiCall(_api.list);

  /// The backend encrypts [key] before storing it.
  Future<SavedServer> create(SavedServer server, {SshKeyFile? key}) =>
      guardApiCall(() => _api.create({
            ...server.toJson(),
            if (key != null)
              'sshKey': {'name': key.name, 'privateKey': key.privateKey},
          }));

  Future<SshKeyFile> loadKey(int id) => guardApiCall(() => _api.key(id));

  Future<void> delete(int id) => guardApiCall(() => _api.delete(id));
}

final serverRepositoryProvider = Provider<ServerRepository>(
    (ref) => ServerRepository(ref.watch(serversApiProvider)));
