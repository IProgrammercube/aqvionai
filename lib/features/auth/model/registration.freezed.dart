// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'registration.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$RegistrationRequest {

 Plan get plan; String get name; String get email; String get password; String get termsVersion; String? get companyName; String? get website; String? get teamSize; String? get country; Tier? get tier;
/// Create a copy of RegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegistrationRequestCopyWith<RegistrationRequest> get copyWith => _$RegistrationRequestCopyWithImpl<RegistrationRequest>(this as RegistrationRequest, _$identity);

  /// Serializes this RegistrationRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistrationRequest&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.name, name) || other.name == name)&&(identical(other.email, email) || other.email == email)&&(identical(other.password, password) || other.password == password)&&(identical(other.termsVersion, termsVersion) || other.termsVersion == termsVersion)&&(identical(other.companyName, companyName) || other.companyName == companyName)&&(identical(other.website, website) || other.website == website)&&(identical(other.teamSize, teamSize) || other.teamSize == teamSize)&&(identical(other.country, country) || other.country == country)&&(identical(other.tier, tier) || other.tier == tier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,plan,name,email,password,termsVersion,companyName,website,teamSize,country,tier);



}

/// @nodoc
abstract mixin class $RegistrationRequestCopyWith<$Res>  {
  factory $RegistrationRequestCopyWith(RegistrationRequest value, $Res Function(RegistrationRequest) _then) = _$RegistrationRequestCopyWithImpl;
@useResult
$Res call({
 Plan plan, String name, String email, String password, String termsVersion, String? companyName, String? website, String? teamSize, String? country, Tier? tier
});




}
/// @nodoc
class _$RegistrationRequestCopyWithImpl<$Res>
    implements $RegistrationRequestCopyWith<$Res> {
  _$RegistrationRequestCopyWithImpl(this._self, this._then);

  final RegistrationRequest _self;
  final $Res Function(RegistrationRequest) _then;

/// Create a copy of RegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? name = null,Object? email = null,Object? password = null,Object? termsVersion = null,Object? companyName = freezed,Object? website = freezed,Object? teamSize = freezed,Object? country = freezed,Object? tier = freezed,}) {
  return _then(_self.copyWith(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as Plan,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,termsVersion: null == termsVersion ? _self.termsVersion : termsVersion // ignore: cast_nullable_to_non_nullable
as String,companyName: freezed == companyName ? _self.companyName : companyName // ignore: cast_nullable_to_non_nullable
as String?,website: freezed == website ? _self.website : website // ignore: cast_nullable_to_non_nullable
as String?,teamSize: freezed == teamSize ? _self.teamSize : teamSize // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier?,
  ));
}

}


/// Adds pattern-matching-related methods to [RegistrationRequest].
extension RegistrationRequestPatterns on RegistrationRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegistrationRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegistrationRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegistrationRequest value)  $default,){
final _that = this;
switch (_that) {
case _RegistrationRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegistrationRequest value)?  $default,){
final _that = this;
switch (_that) {
case _RegistrationRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( Plan plan,  String name,  String email,  String password,  String termsVersion,  String? companyName,  String? website,  String? teamSize,  String? country,  Tier? tier)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegistrationRequest() when $default != null:
return $default(_that.plan,_that.name,_that.email,_that.password,_that.termsVersion,_that.companyName,_that.website,_that.teamSize,_that.country,_that.tier);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( Plan plan,  String name,  String email,  String password,  String termsVersion,  String? companyName,  String? website,  String? teamSize,  String? country,  Tier? tier)  $default,) {final _that = this;
switch (_that) {
case _RegistrationRequest():
return $default(_that.plan,_that.name,_that.email,_that.password,_that.termsVersion,_that.companyName,_that.website,_that.teamSize,_that.country,_that.tier);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( Plan plan,  String name,  String email,  String password,  String termsVersion,  String? companyName,  String? website,  String? teamSize,  String? country,  Tier? tier)?  $default,) {final _that = this;
switch (_that) {
case _RegistrationRequest() when $default != null:
return $default(_that.plan,_that.name,_that.email,_that.password,_that.termsVersion,_that.companyName,_that.website,_that.teamSize,_that.country,_that.tier);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegistrationRequest implements RegistrationRequest {
  const _RegistrationRequest({required this.plan, required this.name, required this.email, required this.password, required this.termsVersion, this.companyName, this.website, this.teamSize, this.country, this.tier});
  factory _RegistrationRequest.fromJson(Map<String, dynamic> json) => _$RegistrationRequestFromJson(json);

@override final  Plan plan;
@override final  String name;
@override final  String email;
@override final  String password;
@override final  String termsVersion;
@override final  String? companyName;
@override final  String? website;
@override final  String? teamSize;
@override final  String? country;
@override final  Tier? tier;

/// Create a copy of RegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegistrationRequestCopyWith<_RegistrationRequest> get copyWith => __$RegistrationRequestCopyWithImpl<_RegistrationRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegistrationRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegistrationRequest&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.name, name) || other.name == name)&&(identical(other.email, email) || other.email == email)&&(identical(other.password, password) || other.password == password)&&(identical(other.termsVersion, termsVersion) || other.termsVersion == termsVersion)&&(identical(other.companyName, companyName) || other.companyName == companyName)&&(identical(other.website, website) || other.website == website)&&(identical(other.teamSize, teamSize) || other.teamSize == teamSize)&&(identical(other.country, country) || other.country == country)&&(identical(other.tier, tier) || other.tier == tier));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,plan,name,email,password,termsVersion,companyName,website,teamSize,country,tier);



}

/// @nodoc
abstract mixin class _$RegistrationRequestCopyWith<$Res> implements $RegistrationRequestCopyWith<$Res> {
  factory _$RegistrationRequestCopyWith(_RegistrationRequest value, $Res Function(_RegistrationRequest) _then) = __$RegistrationRequestCopyWithImpl;
@override @useResult
$Res call({
 Plan plan, String name, String email, String password, String termsVersion, String? companyName, String? website, String? teamSize, String? country, Tier? tier
});




}
/// @nodoc
class __$RegistrationRequestCopyWithImpl<$Res>
    implements _$RegistrationRequestCopyWith<$Res> {
  __$RegistrationRequestCopyWithImpl(this._self, this._then);

  final _RegistrationRequest _self;
  final $Res Function(_RegistrationRequest) _then;

/// Create a copy of RegistrationRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? name = null,Object? email = null,Object? password = null,Object? termsVersion = null,Object? companyName = freezed,Object? website = freezed,Object? teamSize = freezed,Object? country = freezed,Object? tier = freezed,}) {
  return _then(_RegistrationRequest(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as Plan,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,email: null == email ? _self.email : email // ignore: cast_nullable_to_non_nullable
as String,password: null == password ? _self.password : password // ignore: cast_nullable_to_non_nullable
as String,termsVersion: null == termsVersion ? _self.termsVersion : termsVersion // ignore: cast_nullable_to_non_nullable
as String,companyName: freezed == companyName ? _self.companyName : companyName // ignore: cast_nullable_to_non_nullable
as String?,website: freezed == website ? _self.website : website // ignore: cast_nullable_to_non_nullable
as String?,teamSize: freezed == teamSize ? _self.teamSize : teamSize // ignore: cast_nullable_to_non_nullable
as String?,country: freezed == country ? _self.country : country // ignore: cast_nullable_to_non_nullable
as String?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier?,
  ));
}


}


/// @nodoc
mixin _$RegistrationResponse {

/// Whether the email address must be confirmed before logging in.
 bool get confirmationRequired;
/// Create a copy of RegistrationResponse
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegistrationResponseCopyWith<RegistrationResponse> get copyWith => _$RegistrationResponseCopyWithImpl<RegistrationResponse>(this as RegistrationResponse, _$identity);

  /// Serializes this RegistrationResponse to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistrationResponse&&(identical(other.confirmationRequired, confirmationRequired) || other.confirmationRequired == confirmationRequired));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmationRequired);

@override
String toString() {
  return 'RegistrationResponse(confirmationRequired: $confirmationRequired)';
}


}

/// @nodoc
abstract mixin class $RegistrationResponseCopyWith<$Res>  {
  factory $RegistrationResponseCopyWith(RegistrationResponse value, $Res Function(RegistrationResponse) _then) = _$RegistrationResponseCopyWithImpl;
@useResult
$Res call({
 bool confirmationRequired
});




}
/// @nodoc
class _$RegistrationResponseCopyWithImpl<$Res>
    implements $RegistrationResponseCopyWith<$Res> {
  _$RegistrationResponseCopyWithImpl(this._self, this._then);

  final RegistrationResponse _self;
  final $Res Function(RegistrationResponse) _then;

/// Create a copy of RegistrationResponse
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? confirmationRequired = null,}) {
  return _then(_self.copyWith(
confirmationRequired: null == confirmationRequired ? _self.confirmationRequired : confirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RegistrationResponse].
extension RegistrationResponsePatterns on RegistrationResponse {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegistrationResponse value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegistrationResponse() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegistrationResponse value)  $default,){
final _that = this;
switch (_that) {
case _RegistrationResponse():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegistrationResponse value)?  $default,){
final _that = this;
switch (_that) {
case _RegistrationResponse() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool confirmationRequired)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegistrationResponse() when $default != null:
return $default(_that.confirmationRequired);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool confirmationRequired)  $default,) {final _that = this;
switch (_that) {
case _RegistrationResponse():
return $default(_that.confirmationRequired);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool confirmationRequired)?  $default,) {final _that = this;
switch (_that) {
case _RegistrationResponse() when $default != null:
return $default(_that.confirmationRequired);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _RegistrationResponse implements RegistrationResponse {
  const _RegistrationResponse({required this.confirmationRequired});
  factory _RegistrationResponse.fromJson(Map<String, dynamic> json) => _$RegistrationResponseFromJson(json);

/// Whether the email address must be confirmed before logging in.
@override final  bool confirmationRequired;

/// Create a copy of RegistrationResponse
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegistrationResponseCopyWith<_RegistrationResponse> get copyWith => __$RegistrationResponseCopyWithImpl<_RegistrationResponse>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$RegistrationResponseToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegistrationResponse&&(identical(other.confirmationRequired, confirmationRequired) || other.confirmationRequired == confirmationRequired));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,confirmationRequired);

@override
String toString() {
  return 'RegistrationResponse(confirmationRequired: $confirmationRequired)';
}


}

/// @nodoc
abstract mixin class _$RegistrationResponseCopyWith<$Res> implements $RegistrationResponseCopyWith<$Res> {
  factory _$RegistrationResponseCopyWith(_RegistrationResponse value, $Res Function(_RegistrationResponse) _then) = __$RegistrationResponseCopyWithImpl;
@override @useResult
$Res call({
 bool confirmationRequired
});




}
/// @nodoc
class __$RegistrationResponseCopyWithImpl<$Res>
    implements _$RegistrationResponseCopyWith<$Res> {
  __$RegistrationResponseCopyWithImpl(this._self, this._then);

  final _RegistrationResponse _self;
  final $Res Function(_RegistrationResponse) _then;

/// Create a copy of RegistrationResponse
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? confirmationRequired = null,}) {
  return _then(_RegistrationResponse(
confirmationRequired: null == confirmationRequired ? _self.confirmationRequired : confirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$Account {

 String get username; String? get name;/// Null for an account without a plan, which has no limits.
 Plan? get plan;/// The company's name, for a company account.
 String? get company;/// Null for a free trial and an account without a plan.
 Role? get role;/// What was chosen in the registration, or paid for.
 Tier? get tier;/// Whether [expiresAt] is the end of paid time.
 bool get paid;/// Null when there is no limit.
 int? get maxServers;/// Null when the plan has no end. A paid company stays active for a few
/// days longer.
 DateTime? get expiresAt;/// False when the plan has ended.
 bool get active;
/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccountCopyWith<Account> get copyWith => _$AccountCopyWithImpl<Account>(this as Account, _$identity);

  /// Serializes this Account to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Account&&(identical(other.username, username) || other.username == username)&&(identical(other.name, name) || other.name == name)&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.company, company) || other.company == company)&&(identical(other.role, role) || other.role == role)&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.paid, paid) || other.paid == paid)&&(identical(other.maxServers, maxServers) || other.maxServers == maxServers)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,username,name,plan,company,role,tier,paid,maxServers,expiresAt,active);

@override
String toString() {
  return 'Account(username: $username, name: $name, plan: $plan, company: $company, role: $role, tier: $tier, paid: $paid, maxServers: $maxServers, expiresAt: $expiresAt, active: $active)';
}


}

/// @nodoc
abstract mixin class $AccountCopyWith<$Res>  {
  factory $AccountCopyWith(Account value, $Res Function(Account) _then) = _$AccountCopyWithImpl;
@useResult
$Res call({
 String username, String? name, Plan? plan, String? company, Role? role, Tier? tier, bool paid, int? maxServers, DateTime? expiresAt, bool active
});




}
/// @nodoc
class _$AccountCopyWithImpl<$Res>
    implements $AccountCopyWith<$Res> {
  _$AccountCopyWithImpl(this._self, this._then);

  final Account _self;
  final $Res Function(Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? username = null,Object? name = freezed,Object? plan = freezed,Object? company = freezed,Object? role = freezed,Object? tier = freezed,Object? paid = null,Object? maxServers = freezed,Object? expiresAt = freezed,Object? active = null,}) {
  return _then(_self.copyWith(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as Plan?,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as Role?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier?,paid: null == paid ? _self.paid : paid // ignore: cast_nullable_to_non_nullable
as bool,maxServers: freezed == maxServers ? _self.maxServers : maxServers // ignore: cast_nullable_to_non_nullable
as int?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [Account].
extension AccountPatterns on Account {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Account value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Account value)  $default,){
final _that = this;
switch (_that) {
case _Account():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Account value)?  $default,){
final _that = this;
switch (_that) {
case _Account() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String username,  String? name,  Plan? plan,  String? company,  Role? role,  Tier? tier,  bool paid,  int? maxServers,  DateTime? expiresAt,  bool active)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.username,_that.name,_that.plan,_that.company,_that.role,_that.tier,_that.paid,_that.maxServers,_that.expiresAt,_that.active);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String username,  String? name,  Plan? plan,  String? company,  Role? role,  Tier? tier,  bool paid,  int? maxServers,  DateTime? expiresAt,  bool active)  $default,) {final _that = this;
switch (_that) {
case _Account():
return $default(_that.username,_that.name,_that.plan,_that.company,_that.role,_that.tier,_that.paid,_that.maxServers,_that.expiresAt,_that.active);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String username,  String? name,  Plan? plan,  String? company,  Role? role,  Tier? tier,  bool paid,  int? maxServers,  DateTime? expiresAt,  bool active)?  $default,) {final _that = this;
switch (_that) {
case _Account() when $default != null:
return $default(_that.username,_that.name,_that.plan,_that.company,_that.role,_that.tier,_that.paid,_that.maxServers,_that.expiresAt,_that.active);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Account extends Account {
  const _Account({required this.username, this.name, this.plan, this.company, this.role, this.tier, this.paid = false, this.maxServers, this.expiresAt, required this.active}): super._();
  factory _Account.fromJson(Map<String, dynamic> json) => _$AccountFromJson(json);

@override final  String username;
@override final  String? name;
/// Null for an account without a plan, which has no limits.
@override final  Plan? plan;
/// The company's name, for a company account.
@override final  String? company;
/// Null for a free trial and an account without a plan.
@override final  Role? role;
/// What was chosen in the registration, or paid for.
@override final  Tier? tier;
/// Whether [expiresAt] is the end of paid time.
@override@JsonKey() final  bool paid;
/// Null when there is no limit.
@override final  int? maxServers;
/// Null when the plan has no end. A paid company stays active for a few
/// days longer.
@override final  DateTime? expiresAt;
/// False when the plan has ended.
@override final  bool active;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccountCopyWith<_Account> get copyWith => __$AccountCopyWithImpl<_Account>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccountToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _Account&&(identical(other.username, username) || other.username == username)&&(identical(other.name, name) || other.name == name)&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.company, company) || other.company == company)&&(identical(other.role, role) || other.role == role)&&(identical(other.tier, tier) || other.tier == tier)&&(identical(other.paid, paid) || other.paid == paid)&&(identical(other.maxServers, maxServers) || other.maxServers == maxServers)&&(identical(other.expiresAt, expiresAt) || other.expiresAt == expiresAt)&&(identical(other.active, active) || other.active == active));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,username,name,plan,company,role,tier,paid,maxServers,expiresAt,active);

@override
String toString() {
  return 'Account(username: $username, name: $name, plan: $plan, company: $company, role: $role, tier: $tier, paid: $paid, maxServers: $maxServers, expiresAt: $expiresAt, active: $active)';
}


}

/// @nodoc
abstract mixin class _$AccountCopyWith<$Res> implements $AccountCopyWith<$Res> {
  factory _$AccountCopyWith(_Account value, $Res Function(_Account) _then) = __$AccountCopyWithImpl;
@override @useResult
$Res call({
 String username, String? name, Plan? plan, String? company, Role? role, Tier? tier, bool paid, int? maxServers, DateTime? expiresAt, bool active
});




}
/// @nodoc
class __$AccountCopyWithImpl<$Res>
    implements _$AccountCopyWith<$Res> {
  __$AccountCopyWithImpl(this._self, this._then);

  final _Account _self;
  final $Res Function(_Account) _then;

/// Create a copy of Account
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? username = null,Object? name = freezed,Object? plan = freezed,Object? company = freezed,Object? role = freezed,Object? tier = freezed,Object? paid = null,Object? maxServers = freezed,Object? expiresAt = freezed,Object? active = null,}) {
  return _then(_Account(
username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,name: freezed == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String?,plan: freezed == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as Plan?,company: freezed == company ? _self.company : company // ignore: cast_nullable_to_non_nullable
as String?,role: freezed == role ? _self.role : role // ignore: cast_nullable_to_non_nullable
as Role?,tier: freezed == tier ? _self.tier : tier // ignore: cast_nullable_to_non_nullable
as Tier?,paid: null == paid ? _self.paid : paid // ignore: cast_nullable_to_non_nullable
as bool,maxServers: freezed == maxServers ? _self.maxServers : maxServers // ignore: cast_nullable_to_non_nullable
as int?,expiresAt: freezed == expiresAt ? _self.expiresAt : expiresAt // ignore: cast_nullable_to_non_nullable
as DateTime?,active: null == active ? _self.active : active // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
