import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/features/auth/model/registration.dart';

part 'team_member.freezed.dart';
part 'team_member.g.dart';

/// A user of the signed-in user's organisation.
@freezed
abstract class TeamMember with _$TeamMember {
  const factory TeamMember({
    required int id,

    /// The email address.
    required String username,
    String? name,
    required Role role,
    required DateTime createdAt,

    /// Whether the signed-in user may remove this one.
    required bool removable,
  }) = _TeamMember;

  factory TeamMember.fromJson(Map<String, dynamic> json) =>
      _$TeamMemberFromJson(json);
}

/// toString is left out so the password can't be printed by accident.
@Freezed(toStringOverride: false)
abstract class NewTeamMember with _$NewTeamMember {
  const factory NewTeamMember({
    required String name,
    required String email,
    required String password,
    required Role role,
  }) = _NewTeamMember;

  factory NewTeamMember.fromJson(Map<String, dynamic> json) =>
      _$NewTeamMemberFromJson(json);
}
