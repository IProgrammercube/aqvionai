// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'billing.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Billing {

/// False until the owner has set up Razorpay in the backend.
 bool get paymentsEnabled; List<Offer> get offers;/// Newest first.
 List<PastPayment> get payments;
/// Create a copy of Billing
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BillingCopyWith<Billing> get copyWith => _$BillingCopyWithImpl<Billing>(this as Billing, _$identity);

  /// Serializes this Billing to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Billing&&(identical(other.paymentsEnabled, paymentsEnabled) || other.paymentsEnabled == paymentsEnabled)&&const DeepCollectionEquality().equals(other.offers, offers)&&const DeepCollectionEquality().equals(other.payments, payments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,paymentsEnabled,const DeepCollectionEquality().hash(offers),const DeepCollectionEquality().hash(payments));

@override
String toString() {
  return 'Billing(paymentsEnabled: $paymentsEnabled, offers: $offers, payments: $payments)';
}


}

/// @nodoc
abstract mixin class $BillingCopyWith<$Res>  {
  factory $BillingCopyWith(Billing value, $Res Function(Billing) _then) = _$BillingCopyWithImpl;
@useResult
$Res call({
 bool paymentsEnabled, List<Offer> offers, List<PastPayment> payments
});




}
/// @nodoc
class _$BillingCopyWithImpl<$Res>
    implements $BillingCopyWith<$Res> {
  _$BillingCopyWithImpl(this._self, this._then);

  final Billing _self;
  final $Res Function(Billing) _then;

/// Create a copy of Billing
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? paymentsEnabled = null,Object? offers = null,Object? payments = null,}) {
  return _then(_self.copyWith(
paymentsEnabled: null == paymentsEnabled ? _self.paymentsEnabled : paymentsEnabled // ignore: cast_nullable_to_non_nullable
as bool,offers: null == offers ? _self.offers : offers // ignore: cast_nullable_to_non_nullable
as List<Offer>,payments: null == payments ? _self.payments : payments // ignore: cast_nullable_to_non_nullable
as List<PastPayment>,
  ));
}

}


/// Adds pattern-matching-related methods to [Billing].
extension BillingPatterns on Billing {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Billing value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Billing() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Billing value)  $default,){
final _that = this;
switch (_that) {
case _Billing():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Billing value)?  $default,){
final _that = this;
switch (_that) {
case _Billing() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool paymentsEnabled,  List<Offer> offers,  List<PastPayment> payments)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Billing() when $default != null:
return $default(_that.paymentsEnabled,_that.offers,_that.payments);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool paymentsEnabled,  List<Offer> offers,  List<PastPayment> payments)  $default,) {final _that = this;
switch (_that) {
case _Billing():
return $default(_that.paymentsEnabled,_that.offers,_that.payments);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool paymentsEnabled,  List<Offer> offers,  List<PastPayment> payments)?  $default,) {final _that = this;
switch (_that) {
case _Billing() when $default != null:
return $default(_that.paymentsEnabled,_that.offers,_that.payments);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Billing implements Billing {
  const _Billing({required this.paymentsEnabled, required final  List<Offer> offers, required final  List<PastPayment> payments}): _offers = offers,_payments = payments;
  factory _Billing.fromJson(Map<String, dynamic> json) => _$BillingFromJson(json);

/// False until the owner has set up Razorpay in the backend.
@override final  bool paymentsEnabled;
 final  List<Offer> _offers;
@override List<Offer> get offers {
  if (_offers is EqualUnmodifiableListView) return _offers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_offers);
}

/// Newest first.
 final  List<PastPayment> _payments;
/// Newest first.
@override List<PastPayment> get payments {
  if (_payments is EqualUnmodifiableListView) return _payments;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_payments);
}


/// Create a copy of Billing
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BillingCopyWith<_Billing> get copyWith => __$BillingCopyWithImpl<_Billing>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$BillingToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Billing&&(identical(other.paymentsEnabled, paymentsEnabled) || other.paymentsEnabled == paymentsEnabled)&&const DeepCollectionEquality().equals(other._offers, _offers)&&const DeepCollectionEquality().equals(other._payments, _payments));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,paymentsEnabled,const DeepCollectionEquality().hash(_offers),const DeepCollectionEquality().hash(_payments));

@override
String toString() {
  return 'Billing(paymentsEnabled: $paymentsEnabled, offers: $offers, payments: $payments)';
}


}

/// @nodoc
abstract mixin class _$BillingCopyWith<$Res> implements $BillingCopyWith<$Res> {
  factory _$BillingCopyWith(_Billing value, $Res Function(_Billing) _then) = __$BillingCopyWithImpl;
@override @useResult
$Res call({
 bool paymentsEnabled, List<Offer> offers, List<PastPayment> payments
});




}
/// @nodoc
class __$BillingCopyWithImpl<$Res>
    implements _$BillingCopyWith<$Res> {
  __$BillingCopyWithImpl(this._self, this._then);

  final _Billing _self;
  final $Res Function(_Billing) _then;

/// Create a copy of Billing
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? paymentsEnabled = null,Object? offers = null,Object? payments = null,}) {
  return _then(_Billing(
paymentsEnabled: null == paymentsEnabled ? _self.paymentsEnabled : paymentsEnabled // ignore: cast_nullable_to_non_nullable
as bool,offers: null == offers ? _self._offers : offers // ignore: cast_nullable_to_non_nullable
as List<Offer>,payments: null == payments ? _self._payments : payments // ignore: cast_nullable_to_non_nullable
as List<PastPayment>,
  ));
}


}


/// @nodoc
mixin _$Offer {

 Tier get tier; int get amount;
/// Create a copy of Offer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$OfferCopyWith<Offer> get copyWith => _$OfferCopyWithImpl<Offer>(this as Offer, _$identity);

  /// Serializes this Offer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Offer&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tier,amount);

@override
String toString() {
  return 'Offer(tier: $tier, amount: $amount)';
}


}

/// @nodoc
abstract mixin class $OfferCopyWith<$Res>  {
  factory $OfferCopyWith(Offer value, $Res Function(Offer) _then) = _$OfferCopyWithImpl;
@useResult
$Res call({
 Tier tier, int amount
});




}
/// @nodoc
class _$OfferCopyWithImpl<$Res>
    implements $OfferCopyWith<$Res> {
  _$OfferCopyWithImpl(this._self, this._then);

  final Offer _self;
  final $Res Function(Offer) _then;

/// Create a copy of Offer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? tier = null,Object? amount = null,}) {
  return _then(_self.copyWith(
tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [Offer].
extension OfferPatterns on Offer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Offer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Offer() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Offer value)  $default,){
final _that = this;
switch (_that) {
case _Offer():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Offer value)?  $default,){
final _that = this;
switch (_that) {
case _Offer() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Tier tier,  int amount)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Offer() when $default != null:
return $default(_that.tier,_that.amount);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Tier tier,  int amount)  $default,) {final _that = this;
switch (_that) {
case _Offer():
return $default(_that.tier,_that.amount);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Tier tier,  int amount)?  $default,) {final _that = this;
switch (_that) {
case _Offer() when $default != null:
return $default(_that.tier,_that.amount);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Offer implements Offer {
  const _Offer({required this.tier, required this.amount});
  factory _Offer.fromJson(Map<String, dynamic> json) => _$OfferFromJson(json);

@override final  Tier tier;
@override final  int amount;

/// Create a copy of Offer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$OfferCopyWith<_Offer> get copyWith => __$OfferCopyWithImpl<_Offer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$OfferToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Offer&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.amount, amount) || other.amount == amount));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,tier,amount);

@override
String toString() {
  return 'Offer(tier: $tier, amount: $amount)';
}


}

/// @nodoc
abstract mixin class _$OfferCopyWith<$Res> implements $OfferCopyWith<$Res> {
  factory _$OfferCopyWith(_Offer value, $Res Function(_Offer) _then) = __$OfferCopyWithImpl;
@override @useResult
$Res call({
 Tier tier, int amount
});




}
/// @nodoc
class __$OfferCopyWithImpl<$Res>
    implements _$OfferCopyWith<$Res> {
  __$OfferCopyWithImpl(this._self, this._then);

  final _Offer _self;
  final $Res Function(_Offer) _then;

/// Create a copy of Offer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? tier = null,Object? amount = null,}) {
  return _then(_Offer(
tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}


/// @nodoc
mixin _$PastPayment {

 String get id; Tier get tier; int get amount; DateTime get paidAt; DateTime get coversUntil;
/// Create a copy of PastPayment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PastPaymentCopyWith<PastPayment> get copyWith => _$PastPaymentCopyWithImpl<PastPayment>(this as PastPayment, _$identity);

  /// Serializes this PastPayment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PastPayment&&(identical(other.id, id) || other.id == id)&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.coversUntil, coversUntil) || other.coversUntil == coversUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,tier,amount,paidAt,coversUntil);

@override
String toString() {
  return 'PastPayment(id: $id, tier: $tier, amount: $amount, paidAt: $paidAt, coversUntil: $coversUntil)';
}


}

/// @nodoc
abstract mixin class $PastPaymentCopyWith<$Res>  {
  factory $PastPaymentCopyWith(PastPayment value, $Res Function(PastPayment) _then) = _$PastPaymentCopyWithImpl;
@useResult
$Res call({
 String id, Tier tier, int amount, DateTime paidAt, DateTime coversUntil
});




}
/// @nodoc
class _$PastPaymentCopyWithImpl<$Res>
    implements $PastPaymentCopyWith<$Res> {
  _$PastPaymentCopyWithImpl(this._self, this._then);

  final PastPayment _self;
  final $Res Function(PastPayment) _then;

/// Create a copy of PastPayment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? tier = null,Object? amount = null,Object? paidAt = null,Object? coversUntil = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,paidAt: null == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime,coversUntil: null == coversUntil ? _self.coversUntil : coversUntil // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [PastPayment].
extension PastPaymentPatterns on PastPayment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PastPayment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PastPayment() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PastPayment value)  $default,){
final _that = this;
switch (_that) {
case _PastPayment():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PastPayment value)?  $default,){
final _that = this;
switch (_that) {
case _PastPayment() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  Tier tier,  int amount,  DateTime paidAt,  DateTime coversUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PastPayment() when $default != null:
return $default(_that.id,_that.tier,_that.amount,_that.paidAt,_that.coversUntil);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  Tier tier,  int amount,  DateTime paidAt,  DateTime coversUntil)  $default,) {final _that = this;
switch (_that) {
case _PastPayment():
return $default(_that.id,_that.tier,_that.amount,_that.paidAt,_that.coversUntil);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  Tier tier,  int amount,  DateTime paidAt,  DateTime coversUntil)?  $default,) {final _that = this;
switch (_that) {
case _PastPayment() when $default != null:
return $default(_that.id,_that.tier,_that.amount,_that.paidAt,_that.coversUntil);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PastPayment implements PastPayment {
  const _PastPayment({required this.id, required this.tier, required this.amount, required this.paidAt, required this.coversUntil});
  factory _PastPayment.fromJson(Map<String, dynamic> json) => _$PastPaymentFromJson(json);

@override final  String id;
@override final  Tier tier;
@override final  int amount;
@override final  DateTime paidAt;
@override final  DateTime coversUntil;

/// Create a copy of PastPayment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PastPaymentCopyWith<_PastPayment> get copyWith => __$PastPaymentCopyWithImpl<_PastPayment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PastPaymentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PastPayment&&(identical(other.id, id) || other.id == id)&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.amount, amount) || other.amount == amount)&&(identical(other.paidAt, paidAt) || other.paidAt == paidAt)&&(identical(other.coversUntil, coversUntil) || other.coversUntil == coversUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,tier,amount,paidAt,coversUntil);

@override
String toString() {
  return 'PastPayment(id: $id, tier: $tier, amount: $amount, paidAt: $paidAt, coversUntil: $coversUntil)';
}


}

/// @nodoc
abstract mixin class _$PastPaymentCopyWith<$Res> implements $PastPaymentCopyWith<$Res> {
  factory _$PastPaymentCopyWith(_PastPayment value, $Res Function(_PastPayment) _then) = __$PastPaymentCopyWithImpl;
@override @useResult
$Res call({
 String id, Tier tier, int amount, DateTime paidAt, DateTime coversUntil
});




}
/// @nodoc
class __$PastPaymentCopyWithImpl<$Res>
    implements _$PastPaymentCopyWith<$Res> {
  __$PastPaymentCopyWithImpl(this._self, this._then);

  final _PastPayment _self;
  final $Res Function(_PastPayment) _then;

/// Create a copy of PastPayment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? tier = null,Object? amount = null,Object? paidAt = null,Object? coversUntil = null,}) {
  return _then(_PastPayment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,tier: null == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier,amount: null == amount ? _self.amount : amount // ignore: cast_nullable_to_non_nullable
as int,paidAt: null == paidAt ? _self.paidAt : paidAt // ignore: cast_nullable_to_non_nullable
as DateTime,coversUntil: null == coversUntil ? _self.coversUntil : coversUntil // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}


/// @nodoc
mixin _$StartedPayment {

 String get id; String get url;
/// Create a copy of StartedPayment
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StartedPaymentCopyWith<StartedPayment> get copyWith => _$StartedPaymentCopyWithImpl<StartedPayment>(this as StartedPayment, _$identity);

  /// Serializes this StartedPayment to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StartedPayment&&(identical(other.id, id) || other.id == id)&&(identical(other.url, url) || other.url == url));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,url);

@override
String toString() {
  return 'StartedPayment(id: $id, url: $url)';
}


}

/// @nodoc
abstract mixin class $StartedPaymentCopyWith<$Res>  {
  factory $StartedPaymentCopyWith(StartedPayment value, $Res Function(StartedPayment) _then) = _$StartedPaymentCopyWithImpl;
@useResult
$Res call({
 String id, String url
});




}
/// @nodoc
class _$StartedPaymentCopyWithImpl<$Res>
    implements $StartedPaymentCopyWith<$Res> {
  _$StartedPaymentCopyWithImpl(this._self, this._then);

  final StartedPayment _self;
  final $Res Function(StartedPayment) _then;

/// Create a copy of StartedPayment
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? url = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [StartedPayment].
extension StartedPaymentPatterns on StartedPayment {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StartedPayment value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StartedPayment() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StartedPayment value)  $default,){
final _that = this;
switch (_that) {
case _StartedPayment():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StartedPayment value)?  $default,){
final _that = this;
switch (_that) {
case _StartedPayment() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String url)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StartedPayment() when $default != null:
return $default(_that.id,_that.url);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String url)  $default,) {final _that = this;
switch (_that) {
case _StartedPayment():
return $default(_that.id,_that.url);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String url)?  $default,) {final _that = this;
switch (_that) {
case _StartedPayment() when $default != null:
return $default(_that.id,_that.url);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _StartedPayment implements StartedPayment {
  const _StartedPayment({required this.id, required this.url});
  factory _StartedPayment.fromJson(Map<String, dynamic> json) => _$StartedPaymentFromJson(json);

@override final  String id;
@override final  String url;

/// Create a copy of StartedPayment
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StartedPaymentCopyWith<_StartedPayment> get copyWith => __$StartedPaymentCopyWithImpl<_StartedPayment>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$StartedPaymentToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StartedPayment&&(identical(other.id, id) || other.id == id)&&(identical(other.url, url) || other.url == url));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,url);

@override
String toString() {
  return 'StartedPayment(id: $id, url: $url)';
}


}

/// @nodoc
abstract mixin class _$StartedPaymentCopyWith<$Res> implements $StartedPaymentCopyWith<$Res> {
  factory _$StartedPaymentCopyWith(_StartedPayment value, $Res Function(_StartedPayment) _then) = __$StartedPaymentCopyWithImpl;
@override @useResult
$Res call({
 String id, String url
});




}
/// @nodoc
class __$StartedPaymentCopyWithImpl<$Res>
    implements _$StartedPaymentCopyWith<$Res> {
  __$StartedPaymentCopyWithImpl(this._self, this._then);

  final _StartedPayment _self;
  final $Res Function(_StartedPayment) _then;

/// Create a copy of StartedPayment
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? url = null,}) {
  return _then(_StartedPayment(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,url: null == url ? _self.url : url // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}


/// @nodoc
mixin _$PaymentResult {

 PaymentStatus get status; DateTime? get coversUntil;
/// Create a copy of PaymentResult
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PaymentResultCopyWith<PaymentResult> get copyWith => _$PaymentResultCopyWithImpl<PaymentResult>(this as PaymentResult, _$identity);

  /// Serializes this PaymentResult to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PaymentResult&&(identical(other.status, status) || other.status == status)&&(identical(other.coversUntil, coversUntil) || other.coversUntil == coversUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,coversUntil);

@override
String toString() {
  return 'PaymentResult(status: $status, coversUntil: $coversUntil)';
}


}

/// @nodoc
abstract mixin class $PaymentResultCopyWith<$Res>  {
  factory $PaymentResultCopyWith(PaymentResult value, $Res Function(PaymentResult) _then) = _$PaymentResultCopyWithImpl;
@useResult
$Res call({
 PaymentStatus status, DateTime? coversUntil
});




}
/// @nodoc
class _$PaymentResultCopyWithImpl<$Res>
    implements $PaymentResultCopyWith<$Res> {
  _$PaymentResultCopyWithImpl(this._self, this._then);

  final PaymentResult _self;
  final $Res Function(PaymentResult) _then;

/// Create a copy of PaymentResult
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? coversUntil = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,coversUntil: freezed == coversUntil ? _self.coversUntil : coversUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

}


/// Adds pattern-matching-related methods to [PaymentResult].
extension PaymentResultPatterns on PaymentResult {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PaymentResult value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PaymentResult() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PaymentResult value)  $default,){
final _that = this;
switch (_that) {
case _PaymentResult():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PaymentResult value)?  $default,){
final _that = this;
switch (_that) {
case _PaymentResult() when $default != null:
return $default(_that);case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( PaymentStatus status,  DateTime? coversUntil)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PaymentResult() when $default != null:
return $default(_that.status,_that.coversUntil);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( PaymentStatus status,  DateTime? coversUntil)  $default,) {final _that = this;
switch (_that) {
case _PaymentResult():
return $default(_that.status,_that.coversUntil);case _:
  throw StateError('Unexpected subclass');

}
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( PaymentStatus status,  DateTime? coversUntil)?  $default,) {final _that = this;
switch (_that) {
case _PaymentResult() when $default != null:
return $default(_that.status,_that.coversUntil);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PaymentResult implements PaymentResult {
  const _PaymentResult({required this.status, this.coversUntil});
  factory _PaymentResult.fromJson(Map<String, dynamic> json) => _$PaymentResultFromJson(json);

@override final  PaymentStatus status;
@override final  DateTime? coversUntil;

/// Create a copy of PaymentResult
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PaymentResultCopyWith<_PaymentResult> get copyWith => __$PaymentResultCopyWithImpl<_PaymentResult>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PaymentResultToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _PaymentResult&&(identical(other.status, status) || other.status == status)&&(identical(other.coversUntil, coversUntil) || other.coversUntil == coversUntil));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,status,coversUntil);

@override
String toString() {
  return 'PaymentResult(status: $status, coversUntil: $coversUntil)';
}


}

/// @nodoc
abstract mixin class _$PaymentResultCopyWith<$Res> implements $PaymentResultCopyWith<$Res> {
  factory _$PaymentResultCopyWith(_PaymentResult value, $Res Function(_PaymentResult) _then) = __$PaymentResultCopyWithImpl;
@override @useResult
$Res call({
 PaymentStatus status, DateTime? coversUntil
});




}
/// @nodoc
class __$PaymentResultCopyWithImpl<$Res>
    implements _$PaymentResultCopyWith<$Res> {
  __$PaymentResultCopyWithImpl(this._self, this._then);

  final _PaymentResult _self;
  final $Res Function(_PaymentResult) _then;

/// Create a copy of PaymentResult
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? coversUntil = freezed,}) {
  return _then(_PaymentResult(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as PaymentStatus,coversUntil: freezed == coversUntil ? _self.coversUntil : coversUntil // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}


}

// dart format on
