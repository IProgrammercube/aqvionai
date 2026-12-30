// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'billing.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_Billing _$BillingFromJson(Map<String, dynamic> json) => _Billing(
  paymentsEnabled: json['paymentsEnabled'] as bool,
  offers: (json['offers'] as List<dynamic>)
      .map((e) => Offer.fromJson(e as Map<String, dynamic>))
      .toList(),
  payments: (json['payments'] as List<dynamic>)
      .map((e) => PastPayment.fromJson(e as Map<String, dynamic>))
      .toList(),
);

Map<String, dynamic> _$BillingToJson(_Billing instance) => <String, dynamic>{
  'paymentsEnabled': instance.paymentsEnabled,
  'offers': instance.offers,
  'payments': instance.payments,
};

_Offer _$OfferFromJson(Map<String, dynamic> json) => _Offer(
  tier: $enumDecode(_$TierEnumMap, json['tier']),
  amount: (json['amount'] as num).toInt(),
);

Map<String, dynamic> _$OfferToJson(_Offer instance) => <String, dynamic>{
  'tier': _$TierEnumMap[instance.tier]!,
  'amount': instance.amount,
};

const _$TierEnumMap = {
  Tier.solo: 'SOLO',
  Tier.alpha: 'ALPHA',
  Tier.beta: 'BETA',
  Tier.gamma: 'GAMMA',
};

_PastPayment _$PastPaymentFromJson(Map<String, dynamic> json) => _PastPayment(
  id: json['id'] as String,
  tier: $enumDecode(_$TierEnumMap, json['tier']),
  amount: (json['amount'] as num).toInt(),
  paidAt: DateTime.parse(json['paidAt'] as String),
  coversUntil: DateTime.parse(json['coversUntil'] as String),
);

Map<String, dynamic> _$PastPaymentToJson(_PastPayment instance) =>
    <String, dynamic>{
      'id': instance.id,
      'tier': _$TierEnumMap[instance.tier]!,
      'amount': instance.amount,
      'paidAt': instance.paidAt.toIso8601String(),
      'coversUntil': instance.coversUntil.toIso8601String(),
    };

_StartedPayment _$StartedPaymentFromJson(Map<String, dynamic> json) =>
    _StartedPayment(id: json['id'] as String, url: json['url'] as String);

Map<String, dynamic> _$StartedPaymentToJson(_StartedPayment instance) =>
    <String, dynamic>{'id': instance.id, 'url': instance.url};

_PaymentResult _$PaymentResultFromJson(Map<String, dynamic> json) =>
    _PaymentResult(
      status: $enumDecode(_$PaymentStatusEnumMap, json['status']),
      coversUntil: json['coversUntil'] == null
          ? null
          : DateTime.parse(json['coversUntil'] as String),
    );

Map<String, dynamic> _$PaymentResultToJson(_PaymentResult instance) =>
    <String, dynamic>{
      'status': _$PaymentStatusEnumMap[instance.status]!,
      'coversUntil': instance.coversUntil?.toIso8601String(),
    };

const _$PaymentStatusEnumMap = {
  PaymentStatus.open: 'OPEN',
  PaymentStatus.paid: 'PAID',
  PaymentStatus.closed: 'CLOSED',
};
