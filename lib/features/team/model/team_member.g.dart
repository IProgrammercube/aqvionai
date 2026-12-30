// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'team_member.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_TeamMember _$TeamMemberFromJson(Map<String, dynamic> json) => _TeamMember(
  id: (json['id'] as num).toInt(),
  username: json['username'] as String,
  name: json['name'] as String?,
  role: $enumDecode(_$RoleEnumMap, json['role']),
  createdAt: DateTime.parse(json['createdAt'] as String),
  removable: json['removable'] as bool,
);

Map<String, dynamic> _$TeamMemberToJson(_TeamMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'username': instance.username,
      'name': instance.name,
      'role': _$RoleEnumMap[instance.role]!,
      'createdAt': instance.createdAt.toIso8601String(),
      'removable': instance.removable,
    };

const _$RoleEnumMap = {
  Role.admin: 'ADMIN',
  Role.subAdmin: 'SUB_ADMIN',
  Role.platformEngineer: 'PLATFORM_ENGINEER',
  Role.readWriteUser: 'READ_WRITE_USER',
};

_NewTeamMember _$NewTeamMemberFromJson(Map<String, dynamic> json) =>
    _NewTeamMember(
      name: json['name'] as String,
      email: json['email'] as String,
      password: json['password'] as String,
      role: $enumDecode(_$RoleEnumMap, json['role']),
    );

Map<String, dynamic> _$NewTeamMemberToJson(_NewTeamMember instance) =>
    <String, dynamic>{
      'name': instance.name,
      'email': instance.email,
      'password': instance.password,
      'role': _$RoleEnumMap[instance.role]!,
    };
