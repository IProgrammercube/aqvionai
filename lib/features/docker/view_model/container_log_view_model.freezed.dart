// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'container_log_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$ContainerLogState {

/// Oldest first.
 List<String> get lines; bool get isLive; String? get problem;
/// Create a copy of ContainerLogState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ContainerLogStateCopyWith<ContainerLogState> get copyWith => _$ContainerLogStateCopyWithImpl<ContainerLogState>(this as ContainerLogState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ContainerLogState&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.isLive, isLive) || other.isLive == isLive)&&(identical(other.problem, problem) || other.problem == problem));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(lines),isLive,problem);

@override
String toString() {
  return 'ContainerLogState(lines: $lines, isLive: $isLive, problem: $problem)';
}


}

/// @nodoc
abstract mixin class $ContainerLogStateCopyWith<$Res>  {
  factory $ContainerLogStateCopyWith(ContainerLogState value, $Res Function(ContainerLogState) _then) = _$ContainerLogStateCopyWithImpl;
@useResult
$Res call({
 List<String> lines, bool isLive, String? problem
});




}
/// @nodoc
class _$ContainerLogStateCopyWithImpl<$Res>
    implements $ContainerLogStateCopyWith<$Res> {
  _$ContainerLogStateCopyWithImpl(this._self, this._then);

  final ContainerLogState _self;
  final $Res Function(ContainerLogState) _then;

/// Create a copy of ContainerLogState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lines = null,Object? isLive = null,Object? problem = freezed,}) {
  return _then(_self.copyWith(
lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,isLive: null == isLive ? _self.isLive : isLive // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [ContainerLogState].
extension ContainerLogStatePatterns on ContainerLogState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ContainerLogState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ContainerLogState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ContainerLogState value)  $default,){
final _that = this;
switch (_that) {
case _ContainerLogState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ContainerLogState value)?  $default,){
final _that = this;
switch (_that) {
case _ContainerLogState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<String> lines,  bool isLive,  String? problem)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ContainerLogState() when $default != null:
return $default(_that.lines,_that.isLive,_that.problem);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<String> lines,  bool isLive,  String? problem)  $default,) {final _that = this;
switch (_that) {
case _ContainerLogState():
return $default(_that.lines,_that.isLive,_that.problem);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<String> lines,  bool isLive,  String? problem)?  $default,) {final _that = this;
switch (_that) {
case _ContainerLogState() when $default != null:
return $default(_that.lines,_that.isLive,_that.problem);case _:
  return null;

}
}

}

/// @nodoc


class _ContainerLogState implements ContainerLogState {
  const _ContainerLogState({final  List<String> lines = const <String>[], this.isLive = false, this.problem}): _lines = lines;
  

/// Oldest first.
 final  List<String> _lines;
/// Oldest first.
@override@JsonKey() List<String> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

@override@JsonKey() final  bool isLive;
@override final  String? problem;

/// Create a copy of ContainerLogState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ContainerLogStateCopyWith<_ContainerLogState> get copyWith => __$ContainerLogStateCopyWithImpl<_ContainerLogState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ContainerLogState&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.isLive, isLive) || other.isLive == isLive)&&(identical(other.problem, problem) || other.problem == problem));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_lines),isLive,problem);

@override
String toString() {
  return 'ContainerLogState(lines: $lines, isLive: $isLive, problem: $problem)';
}


}

/// @nodoc
abstract mixin class _$ContainerLogStateCopyWith<$Res> implements $ContainerLogStateCopyWith<$Res> {
  factory _$ContainerLogStateCopyWith(_ContainerLogState value, $Res Function(_ContainerLogState) _then) = __$ContainerLogStateCopyWithImpl;
@override @useResult
$Res call({
 List<String> lines, bool isLive, String? problem
});




}
/// @nodoc
class __$ContainerLogStateCopyWithImpl<$Res>
    implements _$ContainerLogStateCopyWith<$Res> {
  __$ContainerLogStateCopyWithImpl(this._self, this._then);

  final _ContainerLogState _self;
  final $Res Function(_ContainerLogState) _then;

/// Create a copy of ContainerLogState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lines = null,Object? isLive = null,Object? problem = freezed,}) {
  return _then(_ContainerLogState(
lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,isLive: null == isLive ? _self.isLive : isLive // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

// dart format on
