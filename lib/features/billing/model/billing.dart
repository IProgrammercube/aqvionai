import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/features/auth/model/registration.dart';

part 'billing.freezed.dart';
part 'billing.g.dart';

/// What the signed-in user can pay for and has paid.
@freezed
abstract class Billing with _$Billing {
  const factory Billing({
    /// False until the owner has set up Razorpay in the backend.
    required bool paymentsEnabled,
    required List<Offer> offers,

    /// Newest first.
    required List<PastPayment> payments,
  }) = _Billing;

  factory Billing.fromJson(Map<String, dynamic> json) =>
      _$BillingFromJson(json);
}

/// Amounts are in paise: 100 paise are 1 rupee.
@freezed
abstract class Offer with _$Offer {
  const factory Offer({required Tier tier, required int amount}) = _Offer;

  factory Offer.fromJson(Map<String, dynamic> json) => _$OfferFromJson(json);
}

@freezed
abstract class PastPayment with _$PastPayment {
  const factory PastPayment({
    required String id,
    required Tier tier,
    required int amount,
    required DateTime paidAt,
    required DateTime coversUntil,
  }) = _PastPayment;

  factory PastPayment.fromJson(Map<String, dynamic> json) =>
      _$PastPaymentFromJson(json);
}

/// A payment to be made on Razorpay's page at [url].
@freezed
abstract class StartedPayment with _$StartedPayment {
  const factory StartedPayment({required String id, required String url}) =
      _StartedPayment;

  factory StartedPayment.fromJson(Map<String, dynamic> json) =>
      _$StartedPaymentFromJson(json);
}

enum PaymentStatus {
  @JsonValue('OPEN')
  open,
  @JsonValue('PAID')
  paid,

  /// Not paid in time, or replaced by a newer payment.
  @JsonValue('CLOSED')
  closed,
}

@freezed
abstract class PaymentResult with _$PaymentResult {
  const factory PaymentResult({
    required PaymentStatus status,
    DateTime? coversUntil,
  }) = _PaymentResult;

  factory PaymentResult.fromJson(Map<String, dynamic> json) =>
      _$PaymentResultFromJson(json);
}
