// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'registration_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$RegistrationState {

 bool get isLoading; String? get error;/// The new account's address, once the registration was accepted.
 String? get registeredEmail;/// Whether that address must be confirmed before logging in.
 bool get confirmationRequired;/// Whether another confirmation link was requested.
 bool get linkRenewed;
/// Create a copy of RegistrationState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$RegistrationStateCopyWith<RegistrationState> get copyWith => _$RegistrationStateCopyWithImpl<RegistrationState>(this as RegistrationState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is RegistrationState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.error, error) || other.error == error)&&(identical(other.registeredEmail, registeredEmail) || other.registeredEmail == registeredEmail)&&(identical(other.confirmationRequired, confirmationRequired) || other.confirmationRequired == confirmationRequired)&&(identical(other.linkRenewed, linkRenewed) || other.linkRenewed == linkRenewed));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,error,registeredEmail,confirmationRequired,linkRenewed);

@override
String toString() {
  return 'RegistrationState(isLoading: $isLoading, error: $error, registeredEmail: $registeredEmail, confirmationRequired: $confirmationRequired, linkRenewed: $linkRenewed)';
}


}

/// @nodoc
abstract mixin class $RegistrationStateCopyWith<$Res>  {
  factory $RegistrationStateCopyWith(RegistrationState value, $Res Function(RegistrationState) _then) = _$RegistrationStateCopyWithImpl;
@useResult
$Res call({
 bool isLoading, String? error, String? registeredEmail, bool confirmationRequired, bool linkRenewed
});




}
/// @nodoc
class _$RegistrationStateCopyWithImpl<$Res>
    implements $RegistrationStateCopyWith<$Res> {
  _$RegistrationStateCopyWithImpl(this._self, this._then);

  final RegistrationState _self;
  final $Res Function(RegistrationState) _then;

/// Create a copy of RegistrationState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? isLoading = null,Object? error = freezed,Object? registeredEmail = freezed,Object? confirmationRequired = null,Object? linkRenewed = null,}) {
  return _then(_self.copyWith(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,registeredEmail: freezed == registeredEmail ? _self.registeredEmail : registeredEmail // ignore: cast_nullable_to_non_nullable
as String?,confirmationRequired: null == confirmationRequired ? _self.confirmationRequired : confirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,linkRenewed: null == linkRenewed ? _self.linkRenewed : linkRenewed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [RegistrationState].
extension RegistrationStatePatterns on RegistrationState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _RegistrationState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _RegistrationState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _RegistrationState value)  $default,){
final _that = this;
switch (_that) {
case _RegistrationState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _RegistrationState value)?  $default,){
final _that = this;
switch (_that) {
case _RegistrationState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool isLoading,  String? error,  String? registeredEmail,  bool confirmationRequired,  bool linkRenewed)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _RegistrationState() when $default != null:
return $default(_that.isLoading,_that.error,_that.registeredEmail,_that.confirmationRequired,_that.linkRenewed);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool isLoading,  String? error,  String? registeredEmail,  bool confirmationRequired,  bool linkRenewed)  $default,) {final _that = this;
switch (_that) {
case _RegistrationState():
return $default(_that.isLoading,_that.error,_that.registeredEmail,_that.confirmationRequired,_that.linkRenewed);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool isLoading,  String? error,  String? registeredEmail,  bool confirmationRequired,  bool linkRenewed)?  $default,) {final _that = this;
switch (_that) {
case _RegistrationState() when $default != null:
return $default(_that.isLoading,_that.error,_that.registeredEmail,_that.confirmationRequired,_that.linkRenewed);case _:
  return null;

}
}

}

/// @nodoc


class _RegistrationState implements RegistrationState {
  const _RegistrationState({this.isLoading = false, this.error, this.registeredEmail, this.confirmationRequired = true, this.linkRenewed = false});
  

@override@JsonKey() final  bool isLoading;
@override final  String? error;
/// The new account's address, once the registration was accepted.
@override final  String? registeredEmail;
/// Whether that address must be confirmed before logging in.
@override@JsonKey() final  bool confirmationRequired;
/// Whether another confirmation link was requested.
@override@JsonKey() final  bool linkRenewed;

/// Create a copy of RegistrationState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$RegistrationStateCopyWith<_RegistrationState> get copyWith => __$RegistrationStateCopyWithImpl<_RegistrationState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _RegistrationState&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&(identical(other.error, error) || other.error == error)&&(identical(other.registeredEmail, registeredEmail) || other.registeredEmail == registeredEmail)&&(identical(other.confirmationRequired, confirmationRequired) || other.confirmationRequired == confirmationRequired)&&(identical(other.linkRenewed, linkRenewed) || other.linkRenewed == linkRenewed));
}


@override
int get hashCode => Object.hash(runtimeType,isLoading,error,registeredEmail,confirmationRequired,linkRenewed);

@override
String toString() {
  return 'RegistrationState(isLoading: $isLoading, error: $error, registeredEmail: $registeredEmail, confirmationRequired: $confirmationRequired, linkRenewed: $linkRenewed)';
}


}

/// @nodoc
abstract mixin class _$RegistrationStateCopyWith<$Res> implements $RegistrationStateCopyWith<$Res> {
  factory _$RegistrationStateCopyWith(_RegistrationState value, $Res Function(_RegistrationState) _then) = __$RegistrationStateCopyWithImpl;
@override @useResult
$Res call({
 bool isLoading, String? error, String? registeredEmail, bool confirmationRequired, bool linkRenewed
});




}
/// @nodoc
class __$RegistrationStateCopyWithImpl<$Res>
    implements _$RegistrationStateCopyWith<$Res> {
  __$RegistrationStateCopyWithImpl(this._self, this._then);

  final _RegistrationState _self;
  final $Res Function(_RegistrationState) _then;

/// Create a copy of RegistrationState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? isLoading = null,Object? error = freezed,Object? registeredEmail = freezed,Object? confirmationRequired = null,Object? linkRenewed = null,}) {
  return _then(_RegistrationState(
isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,registeredEmail: freezed == registeredEmail ? _self.registeredEmail : registeredEmail // ignore: cast_nullable_to_non_nullable
as String?,confirmationRequired: null == confirmationRequired ? _self.confirmationRequired : confirmationRequired // ignore: cast_nullable_to_non_nullable
as bool,linkRenewed: null == linkRenewed ? _self.linkRenewed : linkRenewed // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
