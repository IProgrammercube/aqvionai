// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'connection.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SavedConnection _$SavedConnectionFromJson(Map<String, dynamic> json) =>
    _SavedConnection(
      id: (json['id'] as num).toInt(),
      kind: $enumDecode(_$ConnectionKindEnumMap, json['kind']),
      name: json['name'] as String,
      details: Map<String, String>.from(json['details'] as Map),
      hasSecret: json['hasSecret'] as bool,
    );

Map<String, dynamic> _$SavedConnectionToJson(_SavedConnection instance) =>
    <String, dynamic>{
      'id': instance.id,
      'kind': _$ConnectionKindEnumMap[instance.kind]!,
      'name': instance.name,
      'details': instance.details,
      'hasSecret': instance.hasSecret,
    };

const _$ConnectionKindEnumMap = {
  ConnectionKind.git: 'GIT',
  ConnectionKind.jfrog: 'JFROG',
  ConnectionKind.docker: 'DOCKER',
  ConnectionKind.quay: 'QUAY',
  ConnectionKind.jenkins: 'JENKINS',
};

_ConnectionTest _$ConnectionTestFromJson(Map<String, dynamic> json) =>
    _ConnectionTest(ok: json['ok'] as bool, message: json['message'] as String);

Map<String, dynamic> _$ConnectionTestToJson(_ConnectionTest instance) =>
    <String, dynamic>{'ok': instance.ok, 'message': instance.message};
