import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:retrofit/retrofit.dart';

import 'package:aqvionai/core/network/dio_provider.dart';
import 'package:aqvionai/features/team/model/team_member.dart';

part 'team_api.g.dart';

/// The backend's endpoints for the users of an organisation.
@RestApi()
abstract class TeamApi {
  factory TeamApi(Dio dio) = _TeamApi;

  @GET('/api/v1/team')
  Future<List<TeamMember>> list();

  @POST('/api/v1/team')
  Future<TeamMember> add(@Body() NewTeamMember member);

  @DELETE('/api/v1/team/{id}')
  Future<void> remove(@Path('id') int id);
}

final teamApiProvider =
    Provider<TeamApi>((ref) => TeamApi(ref.watch(dioProvider)));
