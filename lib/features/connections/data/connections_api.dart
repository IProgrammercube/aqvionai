import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/features/connections/model/connection.dart';

part 'connections_api.g.dart';

/// The backend's endpoints for saved logins.
@RestApi()
abstract class ConnectionsApi {
  factory ConnectionsApi(Dio dio) = _ConnectionsApi;

  @GET('/api/v1/connections')
  Future<List<SavedConnection>> list();

  @POST('/api/v1/connections/{kind}')
  Future<SavedConnection> add(@Path('kind') String kind, @Field() String name,
      @Field() Map<String, String> details, @Field() String? secret);

  @PUT('/api/v1/connections/{kind}/{id}')
  Future<SavedConnection> change(
      @Path('kind') String kind,
      @Path('id') int id,
      @Field() String name,
      @Field() Map<String, String> details,
      @Field() String? secret);

  /// Answers with `secret`. For use on a server only.
  @GET('/api/v1/connections/{kind}/{id}/secret')
  Future<Map<String, String>> secret(
      @Path('kind') String kind, @Path('id') int id);

  @DELETE('/api/v1/connections/{kind}/{id}')
  Future<void> delete(@Path('kind') String kind, @Path('id') int id);

  @POST('/api/v1/connections/{kind}/test')
  Future<ConnectionTest> test(@Path('kind') String kind, @Field() int? id,
      @Field() Map<String, String> details, @Field() String? secret);
}

final connectionsApiProvider =
    Provider<ConnectionsApi>((ref) => ConnectionsApi(ref.watch(dioProvider)));
