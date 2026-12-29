import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/team/data/team_repository.dart';
import 'package:aqvionai/features/team/model/team_member.dart';

/// The users of the signed-in user's organisation.
class TeamViewModel extends AsyncNotifier<List<TeamMember>> {
  @override
  Future<List<TeamMember>> build() => ref.watch(teamRepositoryProvider).list();

  Future<void> refresh() async {
    final result =
        await AsyncValue.guard(ref.read(teamRepositoryProvider).list);
    if (ref.mounted) state = result;
  }

  /// Throws an ApiException if the user can't be added.
  Future<void> add(NewTeamMember member) async {
    await ref.read(teamRepositoryProvider).add(member);
    if (ref.mounted) await refresh();
  }

  /// Throws an ApiException if the user can't be removed.
  Future<void> remove(TeamMember member) async {
    try {
      await ref.read(teamRepositoryProvider).remove(member.id);
    } finally {
      if (ref.mounted) await refresh();
    }
  }
}

final teamViewModelProvider =
    AsyncNotifierProvider.autoDispose<TeamViewModel, List<TeamMember>>(
        TeamViewModel.new);
