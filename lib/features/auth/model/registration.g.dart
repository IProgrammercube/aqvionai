// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'registration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_RegistrationRequest _$RegistrationRequestFromJson(Map<String, dynamic> json) =>
    _RegistrationRequest(
      plan: $enumDecode(_$PlanEnumMap, json['plan']),
      name: json['name'] as String,
      email: json['email'] as String,
      password: json['password'] as String,
      termsVersion: json['termsVersion'] as String,
      companyName: json['companyName'] as String?,
      website: json['website'] as String?,
      teamSize: json['teamSize'] as String?,
      country: json['country'] as String?,
      tier: $enumDecodeNullable(_$TierEnumMap, json['tier']),
    );

Map<String, dynamic> _$RegistrationRequestToJson(
  _RegistrationRequest instance,
) => <String, dynamic>{
  'plan': _$PlanEnumMap[instance.plan]!,
  'name': instance.name,
  'email': instance.email,
  'password': instance.password,
  'termsVersion': instance.termsVersion,
  'companyName': instance.companyName,
  'website': instance.website,
  'teamSize': instance.teamSize,
  'country': instance.country,
  'tier': _$TierEnumMap[instance.tier],
};

const _$PlanEnumMap = {Plan.trial: 'TRIAL', Plan.enterprise: 'ENTERPRISE'};

const _$TierEnumMap = {
  Tier.solo: 'SOLO',
  Tier.alpha: 'ALPHA',
  Tier.beta: 'BETA',
  Tier.gamma: 'GAMMA',
};

_RegistrationResponse _$RegistrationResponseFromJson(
  Map<String, dynamic> json,
) => _RegistrationResponse(
  confirmationRequired: json['confirmationRequired'] as bool,
);

Map<String, dynamic> _$RegistrationResponseToJson(
  _RegistrationResponse instance,
) => <String, dynamic>{'confirmationRequired': instance.confirmationRequired};

_Account _$AccountFromJson(Map<String, dynamic> json) => _Account(
  username: json['username'] as String,
  name: json['name'] as String?,
  plan: $enumDecodeNullable(_$PlanEnumMap, json['plan']),
  company: json['company'] as String?,
  role: $enumDecodeNullable(_$RoleEnumMap, json['role']),
  tier: $enumDecodeNullable(_$TierEnumMap, json['tier']),
  paid: json['paid'] as bool? ?? false,
  maxServers: (json['maxServers'] as num?)?.toInt(),
  expiresAt: json['expiresAt'] == null
      ? null
      : DateTime.parse(json['expiresAt'] as String),
  active: json['active'] as bool,
);

Map<String, dynamic> _$AccountToJson(_Account instance) => <String, dynamic>{
  'username': instance.username,
  'name': instance.name,
  'plan': _$PlanEnumMap[instance.plan],
  'company': instance.company,
  'role': _$RoleEnumMap[instance.role],
  'tier': _$TierEnumMap[instance.tier],
  'paid': instance.paid,
  'maxServers': instance.maxServers,
  'expiresAt': instance.expiresAt?.toIso8601String(),
  'active': instance.active,
};

const _$RoleEnumMap = {
  Role.admin: 'ADMIN',
  Role.subAdmin: 'SUB_ADMIN',
  Role.platformEngineer: 'PLATFORM_ENGINEER',
  Role.readWriteUser: 'READ_WRITE_USER',
};
