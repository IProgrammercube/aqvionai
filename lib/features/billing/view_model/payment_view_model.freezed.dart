// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'payment_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$PaymentState {





@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentState);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'PaymentState()';
}


}

/// @nodoc
class $PaymentStateCopyWith<$Res>  {
$PaymentStateCopyWith(PaymentState _, $Res Function(PaymentState) __);
}


/// Adds pattern-matching-related methods to [PaymentState].
extension PaymentStatePatterns on PaymentState {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({TResult Function( PaymentIdle value)?  idle,TResult Function( PaymentStarting value)?  starting,TResult Function( PaymentWaiting value)?  waiting,TResult Function( PaymentPaid value)?  paid,required TResult orElse(),}){
final _that = this;
switch (_that) {
case PaymentIdle() when idle != null:
return idle(_that);case PaymentStarting() when starting != null:
return starting(_that);case PaymentWaiting() when waiting != null:
return waiting(_that);case PaymentPaid() when paid != null:
return paid(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>({required TResult Function( PaymentIdle value)  idle,required TResult Function( PaymentStarting value)  starting,required TResult Function( PaymentWaiting value)  waiting,required TResult Function( PaymentPaid value)  paid,}){
final _that = this;
switch (_that) {
case PaymentIdle():
return idle(_that);case PaymentStarting():
return starting(_that);case PaymentWaiting():
return waiting(_that);case PaymentPaid():
return paid(_that);}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>({TResult? Function( PaymentIdle value)?  idle,TResult? Function( PaymentStarting value)?  starting,TResult? Function( PaymentWaiting value)?  waiting,TResult? Function( PaymentPaid value)?  paid,}){
final _that = this;
switch (_that) {
case PaymentIdle() when idle != null:
return idle(_that);case PaymentStarting() when starting != null:
return starting(_that);case PaymentWaiting() when waiting != null:
return waiting(_that);case PaymentPaid() when paid != null:
return paid(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({TResult Function( String? error)?  idle,TResult Function()?  starting,TResult Function( StartedPayment payment,  Tier tier,  bool browserOpened)?  waiting,TResult Function( Tier tier,  DateTime? coversUntil)?  paid,required TResult orElse(),}) {final _that = this;
switch (_that) {
case PaymentIdle() when idle != null:
return idle(_that.error);case PaymentStarting() when starting != null:
return starting();case PaymentWaiting() when waiting != null:
return waiting(_that.payment,_that.tier,_that.browserOpened);case PaymentPaid() when paid != null:
return paid(_that.tier,_that.coversUntil);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>({required TResult Function( String? error)  idle,required TResult Function()  starting,required TResult Function( StartedPayment payment,  Tier tier,  bool browserOpened)  waiting,required TResult Function( Tier tier,  DateTime? coversUntil)  paid,}) {final _that = this;
switch (_that) {
case PaymentIdle():
return idle(_that.error);case PaymentStarting():
return starting();case PaymentWaiting():
return waiting(_that.payment,_that.tier,_that.browserOpened);case PaymentPaid():
return paid(_that.tier,_that.coversUntil);}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>({TResult? Function( String? error)?  idle,TResult? Function()?  starting,TResult? Function( StartedPayment payment,  Tier tier,  bool browserOpened)?  waiting,TResult? Function( Tier tier,  DateTime? coversUntil)?  paid,}) {final _that = this;
switch (_that) {
case PaymentIdle() when idle != null:
return idle(_that.error);case PaymentStarting() when starting != null:
return starting();case PaymentWaiting() when waiting != null:
return waiting(_that.payment,_that.tier,_that.browserOpened);case PaymentPaid() when paid != null:
return paid(_that.tier,_that.coversUntil);case _:
  return null;

}
}

}

/// @nodoc


class PaymentIdle implements PaymentState {
  const PaymentIdle({this.error});
  

 final  String? error;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentIdleCopyWith<PaymentIdle> get copyWith => _$PaymentIdleCopyWithImpl<PaymentIdle>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentIdle&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,error);

@override
String toString() {
  return 'PaymentState.idle(error: $error)';
}


}

/// @nodoc
abstract mixin class $PaymentIdleCopyWith<$Res> implements $PaymentStateCopyWith<$Res> {
  factory $PaymentIdleCopyWith(PaymentIdle value, $Res Function(PaymentIdle) _then) = _$PaymentIdleCopyWithImpl;
@useResult
$Res call({
 String? error
});




}
/// @nodoc
class _$PaymentIdleCopyWithImpl<$Res>
    implements $PaymentIdleCopyWith<$Res> {
  _$PaymentIdleCopyWithImpl(this._self, this._then);

  final PaymentIdle _self;
  final $Res Function(PaymentIdle) _then;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? error = freezed,}) {
  return _then(PaymentIdle(
error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc


class PaymentStarting implements PaymentState {
  const PaymentStarting();
  






@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentStarting);
}


@override
int get hashCode => runtimeType.hashCode;

@override
String toString() {
  return 'PaymentState.starting()';
}


}




/// @nodoc


class PaymentWaiting implements PaymentState {
  const PaymentWaiting({required this.payment, required this.tier, this.browserOpened = true});
  

 final  StartedPayment payment;
 final  Tier tier;
@JsonKey() final  bool browserOpened;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentWaitingCopyWith<PaymentWaiting> get copyWith => _$PaymentWaitingCopyWithImpl<PaymentWaiting>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentWaiting&&(identical(other.payment, payment) || other.payment == payment)&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.browserOpened, browserOpened) || other.browserOpened == browserOpened));
}


@override
int get hashCode => Object.hash(runtimeType,payment,tier,browserOpened);

@override
String toString() {
  return 'PaymentState.waiting(payment: $payment, tier: $tier, browserOpened: $browserOpened)';
}


}

/// @nodoc
abstract mixin class $PaymentWaitingCopyWith<$Res> implements $PaymentStateCopyWith<$Res> {
  factory $PaymentWaitingCopyWith(PaymentWaiting value, $Res Function(PaymentWaiting) _then) = _$PaymentWaitingCopyWithImpl;
@useResult
$Res call({
 StartedPayment payment, Tier tier, bool browserOpened
});


$StartedPaymentCopyWith<$Res> get payment;

}
/// @nodoc
class _$PaymentWaitingCopyWithImpl<$Res>
    implements $PaymentWaitingCopyWith<$Res> {
  _$PaymentWaitingCopyWithImpl(this._self, this._then);

  final PaymentWaiting _self;
  final $Res Function(PaymentWaiting) _then;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? payment = null,Object? tier = null,Object? browserOpened = null,}) {
  return _then(PaymentWaiting(
payment: null == payment ? _self.payment : payment // ignore: cast_nullable_to_non_nullable
as StartedPayment,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,browserOpened: null == browserOpened ? _self.browserOpened : browserOpened // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StartedPaymentCopyWith<$Res> get payment {
  
  return $StartedPaymentCopyWith<$Res>(_self.payment, (value) {
    return _then(_self.copyWith(payment: value));
  });
}
}

/// @nodoc


class PaymentPaid implements PaymentState {
  const PaymentPaid({required this.tier, this.coversUntil});
  

 final  Tier tier;
 final  DateTime? coversUntil;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentPaidCopyWith<PaymentPaid> get copyWith => _$PaymentPaidCopyWithImpl<PaymentPaid>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentPaid&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.coversUntil, coversUntil) || other.coversUntil == coversUntil));
}


@override
int get hashCode => Object.hash(runtimeType,tier,coversUntil);

@override
String toString() {
  return 'PaymentState.paid(tier: $tier, coversUntil: $coversUntil)';
}


}

/// @nodoc
abstract mixin class $PaymentPaidCopyWith<$Res> implements $PaymentStateCopyWith<$Res> {
  factory $PaymentPaidCopyWith(PaymentPaid value, $Res Function(PaymentPaid) _then) = _$PaymentPaidCopyWithImpl;
@useResult
$Res call({
 Tier tier, DateTime? coversUntil
});




}
/// @nodoc
class _$PaymentPaidCopyWithImpl<$Res>
    implements $PaymentPaidCopyWith<$Res> {
  _$PaymentPaidCopyWithImpl(this._self, this._then);

  final PaymentPaid _self;
  final $Res Function(PaymentPaid) _then;

/// Create a copy of PaymentState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') $Res call({Object? tier = null,Object? coversUntil = freezed,}) {
  return _then(PaymentPaid(
tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,coversUntil: freezed == coversUntil ? _self.coversUntil : coversUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
