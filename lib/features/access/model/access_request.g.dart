// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'access_request.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_AccessRequest _$AccessRequestFromJson(Map<String, dynamic> json) =>
    _AccessRequest(
      id: (json['id'] as num).toInt(),
      userName: json['userName'] as String?,
      userEmail: json['userEmail'] as String,
      serverName: json['serverName'] as String,
      projectName: json['projectName'] as String,
      reason: json['reason'] as String,
      status: $enumDecode(_$ServerAccessEnumMap, json['status']),
      requestedAt: DateTime.parse(json['requestedAt'] as String),
    );

Map<String, dynamic> _$AccessRequestToJson(_AccessRequest instance) =>
    <String, dynamic>{
      'id': instance.id,
      'userName': instance.userName,
      'userEmail': instance.userEmail,
      'serverName': instance.serverName,
      'projectName': instance.projectName,
      'reason': instance.reason,
      'status': _$ServerAccessEnumMap[instance.status]!,
      'requestedAt': instance.requestedAt.toIso8601String(),
    };

const _$ServerAccessEnumMap = {
  ServerAccess.none: 'NONE',
  ServerAccess.pending: 'PENDING',
  ServerAccess.approved: 'APPROVED',
  ServerAccess.declined: 'DECLINED',
};
