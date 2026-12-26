// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'add_server_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$AddServerState {

 int get step; bool get isSaving; bool get isTesting;/// Result of the last connection test. Null before a test.
 ConnectionTest? get connectionTest; String? get error;
/// Create a copy of AddServerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AddServerStateCopyWith<AddServerState> get copyWith => _$AddServerStateCopyWithImpl<AddServerState>(this as AddServerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AddServerState&&(identical(other.step, step) || other.step == step)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.isTesting, isTesting) || other.isTesting == isTesting)&&(identical(other.connectionTest, connectionTest) || other.connectionTest == connectionTest)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,step,isSaving,isTesting,connectionTest,error);

@override
String toString() {
  return 'AddServerState(step: $step, isSaving: $isSaving, isTesting: $isTesting, connectionTest: $connectionTest, error: $error)';
}


}

/// @nodoc
abstract mixin class $AddServerStateCopyWith<$Res>  {
  factory $AddServerStateCopyWith(AddServerState value, $Res Function(AddServerState) _then) = _$AddServerStateCopyWithImpl;
@useResult
$Res call({
 int step, bool isSaving, bool isTesting, ConnectionTest? connectionTest, String? error
});




}
/// @nodoc
class _$AddServerStateCopyWithImpl<$Res>
    implements $AddServerStateCopyWith<$Res> {
  _$AddServerStateCopyWithImpl(this._self, this._then);

  final AddServerState _self;
  final $Res Function(AddServerState) _then;

/// Create a copy of AddServerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? step = null,Object? isSaving = null,Object? isTesting = null,Object? connectionTest = freezed,Object? error = freezed,}) {
  return _then(_self.copyWith(
step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,isTesting: null == isTesting ? _self.isTesting : isTesting // ignore: cast_nullable_to_non_nullable
as bool,connectionTest: freezed == connectionTest ? _self.connectionTest : connectionTest // ignore: cast_nullable_to_non_nullable
as ConnectionTest?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [AddServerState].
extension AddServerStatePatterns on AddServerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AddServerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AddServerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AddServerState value)  $default,){
final _that = this;
switch (_that) {
case _AddServerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AddServerState value)?  $default,){
final _that = this;
switch (_that) {
case _AddServerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int step,  bool isSaving,  bool isTesting,  ConnectionTest? connectionTest,  String? error)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AddServerState() when $default != null:
return $default(_that.step,_that.isSaving,_that.isTesting,_that.connectionTest,_that.error);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int step,  bool isSaving,  bool isTesting,  ConnectionTest? connectionTest,  String? error)  $default,) {final _that = this;
switch (_that) {
case _AddServerState():
return $default(_that.step,_that.isSaving,_that.isTesting,_that.connectionTest,_that.error);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int step,  bool isSaving,  bool isTesting,  ConnectionTest? connectionTest,  String? error)?  $default,) {final _that = this;
switch (_that) {
case _AddServerState() when $default != null:
return $default(_that.step,_that.isSaving,_that.isTesting,_that.connectionTest,_that.error);case _:
  return null;

}
}

}

/// @nodoc


class _AddServerState implements AddServerState {
  const _AddServerState({this.step = 0, this.isSaving = false, this.isTesting = false, this.connectionTest, this.error});
  

@override@JsonKey() final  int step;
@override@JsonKey() final  bool isSaving;
@override@JsonKey() final  bool isTesting;
/// Result of the last connection test. Null before a test.
@override final  ConnectionTest? connectionTest;
@override final  String? error;

/// Create a copy of AddServerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AddServerStateCopyWith<_AddServerState> get copyWith => __$AddServerStateCopyWithImpl<_AddServerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AddServerState&&(identical(other.step, step) || other.step == step)&&(identical(other.isSaving, isSaving) || other.isSaving == isSaving)&&(identical(other.isTesting, isTesting) || other.isTesting == isTesting)&&(identical(other.connectionTest, connectionTest) || other.connectionTest == connectionTest)&&(identical(other.error, error) || other.error == error));
}


@override
int get hashCode => Object.hash(runtimeType,step,isSaving,isTesting,connectionTest,error);

@override
String toString() {
  return 'AddServerState(step: $step, isSaving: $isSaving, isTesting: $isTesting, connectionTest: $connectionTest, error: $error)';
}


}

/// @nodoc
abstract mixin class _$AddServerStateCopyWith<$Res> implements $AddServerStateCopyWith<$Res> {
  factory _$AddServerStateCopyWith(_AddServerState value, $Res Function(_AddServerState) _then) = __$AddServerStateCopyWithImpl;
@override @useResult
$Res call({
 int step, bool isSaving, bool isTesting, ConnectionTest? connectionTest, String? error
});




}
/// @nodoc
class __$AddServerStateCopyWithImpl<$Res>
    implements _$AddServerStateCopyWith<$Res> {
  __$AddServerStateCopyWithImpl(this._self, this._then);

  final _AddServerState _self;
  final $Res Function(_AddServerState) _then;

/// Create a copy of AddServerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? step = null,Object? isSaving = null,Object? isTesting = null,Object? connectionTest = freezed,Object? error = freezed,}) {
  return _then(_AddServerState(
step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,isSaving: null == isSaving ? _self.isSaving : isSaving // ignore: cast_nullable_to_non_nullable
as bool,isTesting: null == isTesting ? _self.isTesting : isTesting // ignore: cast_nullable_to_non_nullable
as bool,connectionTest: freezed == connectionTest ? _self.connectionTest : connectionTest // ignore: cast_nullable_to_non_nullable
as ConnectionTest?,error: freezed == error ? _self.error : error // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
