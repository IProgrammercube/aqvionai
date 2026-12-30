import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/features/access/model/access_request.dart';

part 'access_api.g.dart';

/// The backend's endpoints for access to an organisation's servers.
@RestApi()
abstract class AccessApi {
  factory AccessApi(Dio dio) = _AccessApi;

  @POST('/api/v1/servers/{id}/access-requests')
  Future<void> ask(@Path('id') int serverId, @Field() String projectName,
      @Field() String reason);

  @GET('/api/v1/access-requests')
  Future<List<AccessRequest>> list();

  @GET('/api/v1/access-requests/mine')
  Future<List<AccessRequest>> listOwn();

  @POST('/api/v1/access-requests/mine/seen')
  Future<void> markSeen(@Field() String until);

  @POST('/api/v1/access-requests/{id}/approve')
  Future<void> approve(@Path('id') int id);

  @POST('/api/v1/access-requests/{id}/decline')
  Future<void> decline(@Path('id') int id);
}

final accessApiProvider =
    Provider<AccessApi>((ref) => AccessApi(ref.watch(dioProvider)));
