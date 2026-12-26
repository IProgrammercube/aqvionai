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

 List<TerminalLine> get lines; TerminalStatus get status;/// Name of the key that will be used.
 String? get keyName;/// The connected user and host.
 String get login; String get directory; bool get isRunning;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;
/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$TerminalStateCopyWith<TerminalState> get copyWith => _$TerminalStateCopyWithImpl<TerminalState>(this as TerminalState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is TerminalState&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.status, status) || other.status == status)&&(identical(other.keyName, keyName) || other.keyName == keyName)&&(identical(other.login, login) || other.login == login)&&(identical(other.directory, directory) || other.directory == directory)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(lines),status,keyName,login,directory,isRunning,changedFingerprint);

@override
String toString() {
  return 'TerminalState(lines: $lines, status: $status, keyName: $keyName, login: $login, directory: $directory, isRunning: $isRunning, changedFingerprint: $changedFingerprint)';
}


}

/// @nodoc
abstract mixin class $TerminalStateCopyWith<$Res>  {
  factory $TerminalStateCopyWith(TerminalState value, $Res Function(TerminalState) _then) = _$TerminalStateCopyWithImpl;
@useResult
$Res call({
 List<TerminalLine> lines, TerminalStatus status, String? keyName, String login, String directory, bool isRunning, String? changedFingerprint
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
@pragma('vm:prefer-inline') @override $Res call({Object? lines = null,Object? status = null,Object? keyName = freezed,Object? login = null,Object? directory = null,Object? isRunning = null,Object? changedFingerprint = freezed,}) {
  return _then(_self.copyWith(
lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<TerminalLine>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TerminalStatus,keyName: freezed == keyName ? _self.keyName : keyName // ignore: cast_nullable_to_non_nullable
as String?,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,directory: null == directory ? _self.directory : directory // ignore: cast_nullable_to_non_nullable
as String,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<TerminalLine> lines,  TerminalStatus status,  String? keyName,  String login,  String directory,  bool isRunning,  String? changedFingerprint)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.lines,_that.status,_that.keyName,_that.login,_that.directory,_that.isRunning,_that.changedFingerprint);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<TerminalLine> lines,  TerminalStatus status,  String? keyName,  String login,  String directory,  bool isRunning,  String? changedFingerprint)  $default,) {final _that = this;
switch (_that) {
case _TerminalState():
return $default(_that.lines,_that.status,_that.keyName,_that.login,_that.directory,_that.isRunning,_that.changedFingerprint);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<TerminalLine> lines,  TerminalStatus status,  String? keyName,  String login,  String directory,  bool isRunning,  String? changedFingerprint)?  $default,) {final _that = this;
switch (_that) {
case _TerminalState() when $default != null:
return $default(_that.lines,_that.status,_that.keyName,_that.login,_that.directory,_that.isRunning,_that.changedFingerprint);case _:
  return null;

}
}

}

/// @nodoc


class _TerminalState implements TerminalState {
  const _TerminalState({final  List<TerminalLine> lines = const <TerminalLine>[], this.status = TerminalStatus.disconnected, this.keyName, this.login = '', this.directory = '~', this.isRunning = false, this.changedFingerprint}): _lines = lines;
  

 final  List<TerminalLine> _lines;
@override@JsonKey() List<TerminalLine> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

@override@JsonKey() final  TerminalStatus status;
/// Name of the key that will be used.
@override final  String? keyName;
/// The connected user and host.
@override@JsonKey() final  String login;
@override@JsonKey() final  String directory;
@override@JsonKey() final  bool isRunning;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;

/// Create a copy of TerminalState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$TerminalStateCopyWith<_TerminalState> get copyWith => __$TerminalStateCopyWithImpl<_TerminalState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _TerminalState&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.status, status) || other.status == status)&&(identical(other.keyName, keyName) || other.keyName == keyName)&&(identical(other.login, login) || other.login == login)&&(identical(other.directory, directory) || other.directory == directory)&&(identical(other.isRunning, isRunning) || other.isRunning == isRunning)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_lines),status,keyName,login,directory,isRunning,changedFingerprint);

@override
String toString() {
  return 'TerminalState(lines: $lines, status: $status, keyName: $keyName, login: $login, directory: $directory, isRunning: $isRunning, changedFingerprint: $changedFingerprint)';
}


}

/// @nodoc
abstract mixin class _$TerminalStateCopyWith<$Res> implements $TerminalStateCopyWith<$Res> {
  factory _$TerminalStateCopyWith(_TerminalState value, $Res Function(_TerminalState) _then) = __$TerminalStateCopyWithImpl;
@override @useResult
$Res call({
 List<TerminalLine> lines, TerminalStatus status, String? keyName, String login, String directory, bool isRunning, String? changedFingerprint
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
@override @pragma('vm:prefer-inline') $Res call({Object? lines = null,Object? status = null,Object? keyName = freezed,Object? login = null,Object? directory = null,Object? isRunning = null,Object? changedFingerprint = freezed,}) {
  return _then(_TerminalState(
lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<TerminalLine>,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as TerminalStatus,keyName: freezed == keyName ? _self.keyName : keyName // ignore: cast_nullable_to_non_nullable
as String?,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,directory: null == directory ? _self.directory : directory // ignore: cast_nullable_to_non_nullable
as String,isRunning: null == isRunning ? _self.isRunning : isRunning // ignore: cast_nullable_to_non_nullable
as bool,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
