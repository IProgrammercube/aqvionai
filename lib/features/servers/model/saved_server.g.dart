// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'saved_server.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_SavedServer _$SavedServerFromJson(Map<String, dynamic> json) => _SavedServer(
  id: (json['id'] as num?)?.toInt(),
  name: json['name'] as String,
  host: json['host'] as String,
  port: (json['port'] as num?)?.toInt() ?? 22,
  username: json['username'] as String,
  group: json['group'] as String?,
  description: json['description'] as String?,
  tags:
      (json['tags'] as List<dynamic>?)?.map((e) => e as String).toList() ??
      const <String>[],
  cloudProvider: json['cloudProvider'] as String?,
  cloudRegion: json['cloudRegion'] as String?,
  cloudInstanceId: json['cloudInstanceId'] as String?,
  sshKeyName: json['sshKeyName'] as String?,
  access:
      $enumDecodeNullable(_$ServerAccessEnumMap, json['access']) ??
      ServerAccess.approved,
);

Map<String, dynamic> _$SavedServerToJson(_SavedServer instance) =>
    <String, dynamic>{
      'name': instance.name,
      'host': instance.host,
      'port': instance.port,
      'username': instance.username,
      'group': instance.group,
      'description': instance.description,
      'tags': instance.tags,
      'cloudProvider': instance.cloudProvider,
      'cloudRegion': instance.cloudRegion,
      'cloudInstanceId': instance.cloudInstanceId,
    };

const _$ServerAccessEnumMap = {
  ServerAccess.none: 'NONE',
  ServerAccess.pending: 'PENDING',
  ServerAccess.approved: 'APPROVED',
  ServerAccess.declined: 'DECLINED',
};
