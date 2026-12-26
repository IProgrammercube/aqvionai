import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

part 'servers_api.g.dart';

/// The backend's saved server endpoints.
@RestApi()
abstract class ServersApi {
  factory ServersApi(Dio dio) = _ServersApi;

  @GET('/api/v1/servers')
  Future<List<SavedServer>> list();

  @POST('/api/v1/servers')
  Future<SavedServer> create(@Body() Map<String, dynamic> server);

  @GET('/api/v1/servers/{id}/ssh-key')
  Future<SshKeyFile> key(@Path('id') int id);

  @DELETE('/api/v1/servers/{id}')
  Future<void> delete(@Path('id') int id);
}

final serversApiProvider =
    Provider<ServersApi>((ref) => ServersApi(ref.watch(dioProvider)));
