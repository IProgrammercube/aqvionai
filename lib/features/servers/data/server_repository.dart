import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/servers/data/servers_api.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

class ServerRepository {
  ServerRepository(this._api);

  final ServersApi _api;

  Future<List<SavedServer>> list() => guardApiCall(_api.list);

  Future<SavedServer> create(SavedServer server) =>
      guardApiCall(() => _api.create(server));

  Future<void> delete(int id) => guardApiCall(() => _api.delete(id));
}

final serverRepositoryProvider = Provider<ServerRepository>(
    (ref) => ServerRepository(ref.watch(serversApiProvider)));
