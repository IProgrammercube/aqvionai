import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/team/data/team_api.dart';
import 'package:aqvionai/features/team/model/team_member.dart';

class TeamRepository {
  TeamRepository(this._api);

  final TeamApi _api;

  Future<List<TeamMember>> list() => guardApiCall(_api.list);

  Future<TeamMember> add(NewTeamMember member) =>
      guardApiCall(() => _api.add(member));

  Future<void> remove(int id) => guardApiCall(() => _api.remove(id));
}

final teamRepositoryProvider = Provider<TeamRepository>(
    (ref) => TeamRepository(ref.watch(teamApiProvider)));
