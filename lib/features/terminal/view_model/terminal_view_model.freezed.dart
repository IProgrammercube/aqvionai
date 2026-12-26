// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'terminal_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$TerminalState {

 ConnectionStatus get status;/// Name of the key that will be used.
 String? get keyName;/// The user and host last connected to. Empty before the first connection.
 String get login;/// Why the last connection failed or ended.
 ConnectionNotice? get notice;/// Whether Ctrl applies to the next typed letter.
 bool get ctrlArmed;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;
/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TerminalStateCopyWith<TerminalState> get copyWith => _$TerminalStateCopyWithImpl<TerminalState>(this as TerminalState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TerminalState&&(identical(other.status, status) || other.status == status)&&(identical(other.keyName, keyName) || other.keyName == keyName)&&(identical(other.login, login) || other.login == login)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.ctrlArmed, ctrlArmed) || other.ctrlArmed == ctrlArmed)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,status,keyName,login,notice,ctrlArmed,changedFingerprint);

@override
String toString() {
  return 'TerminalState(status: $status, keyName: $keyName, login: $login, notice: $notice, ctrlArmed: $ctrlArmed, changedFingerprint: $changedFingerprint)';
}


}

/// @nodoc
abstract mixin class $TerminalStateCopyWith<$Res>  {
  factory $TerminalStateCopyWith(TerminalState value, $Res Function(TerminalState) _then) = _$TerminalStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, String? keyName, String login, ConnectionNotice? notice, bool ctrlArmed, String? changedFingerprint
});




}
/// @nodoc
class _$TerminalStateCopyWithImpl<$Res>
    implements $TerminalStateCopyWith<$Res> {
  _$TerminalStateCopyWithImpl(this._self, this._then);

  final TerminalState _self;
  final $Res Function(TerminalState) _then;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? keyName = freezed,Object? login = null,Object? notice = freezed,Object? ctrlArmed = null,Object? changedFingerprint = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,keyName: freezed == keyName ? _self.keyName : keyName // ignore: cast_nullable_to_non_nullable
as String?,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,ctrlArmed: null == ctrlArmed ? _self.ctrlArmed : ctrlArmed // ignore: cast_nullable_to_non_nullable
as bool,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [TerminalState].
extension TerminalStatePatterns on TerminalState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _TerminalState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _TerminalState value)  $default,){
final _that = this;
switch (_that) {
case _TerminalState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _TerminalState value)?  $default,){
final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  String? keyName,  String login,  ConnectionNotice? notice,  bool ctrlArmed,  String? changedFingerprint)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.status,_that.keyName,_that.login,_that.notice,_that.ctrlArmed,_that.changedFingerprint);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  String? keyName,  String login,  ConnectionNotice? notice,  bool ctrlArmed,  String? changedFingerprint)  $default,) {final _that = this;
switch (_that) {
case _TerminalState():
return $default(_that.status,_that.keyName,_that.login,_that.notice,_that.ctrlArmed,_that.changedFingerprint);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  String? keyName,  String login,  ConnectionNotice? notice,  bool ctrlArmed,  String? changedFingerprint)?  $default,) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.status,_that.keyName,_that.login,_that.notice,_that.ctrlArmed,_that.changedFingerprint);case _:
  return null;

}
}

}

/// @nodoc


class _TerminalState implements TerminalState {
  const _TerminalState({this.status = ConnectionStatus.disconnected, this.keyName, this.login = '', this.notice, this.ctrlArmed = false, this.changedFingerprint});
  

@override@JsonKey() final  ConnectionStatus status;
/// Name of the key that will be used.
@override final  String? keyName;
/// The user and host last connected to. Empty before the first connection.
@override@JsonKey() final  String login;
/// Why the last connection failed or ended.
@override final  ConnectionNotice? notice;
/// Whether Ctrl applies to the next typed letter.
@override@JsonKey() final  bool ctrlArmed;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TerminalStateCopyWith<_TerminalState> get copyWith => __$TerminalStateCopyWithImpl<_TerminalState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TerminalState&&(identical(other.status, status) || other.status == status)&&(identical(other.keyName, keyName) || other.keyName == keyName)&&(identical(other.login, login) || other.login == login)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.ctrlArmed, ctrlArmed) || other.ctrlArmed == ctrlArmed)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,status,keyName,login,notice,ctrlArmed,changedFingerprint);

@override
String toString() {
  return 'TerminalState(status: $status, keyName: $keyName, login: $login, notice: $notice, ctrlArmed: $ctrlArmed, changedFingerprint: $changedFingerprint)';
}


}

/// @nodoc
abstract mixin class _$TerminalStateCopyWith<$Res> implements $TerminalStateCopyWith<$Res> {
  factory _$TerminalStateCopyWith(_TerminalState value, $Res Function(_TerminalState) _then) = __$TerminalStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, String? keyName, String login, ConnectionNotice? notice, bool ctrlArmed, String? changedFingerprint
});




}
/// @nodoc
class __$TerminalStateCopyWithImpl<$Res>
    implements _$TerminalStateCopyWith<$Res> {
  __$TerminalStateCopyWithImpl(this._self, this._then);

  final _TerminalState _self;
  final $Res Function(_TerminalState) _then;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? keyName = freezed,Object? login = null,Object? notice = freezed,Object? ctrlArmed = null,Object? changedFingerprint = freezed,}) {
  return _then(_TerminalState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,keyName: freezed == keyName ? _self.keyName : keyName // ignore: cast_nullable_to_non_nullable
as String?,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,ctrlArmed: null == ctrlArmed ? _self.ctrlArmed : ctrlArmed // ignore: cast_nullable_to_non_nullable
as bool,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
