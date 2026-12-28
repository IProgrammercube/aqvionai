// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'log_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$LogState {

/// The latest [LogViewModel.maxLines], oldest first.
 List<LogLine> get lines;/// Log files that the service writes itself.
 List<String> get files;/// The one that is shown. Null for the server's own log.
 String? get file;/// Whether new lines are arriving.
 bool get isLive; String? get problem; bool get isDownloading;
/// Create a copy of LogState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$LogStateCopyWith<LogState> get copyWith => _$LogStateCopyWithImpl<LogState>(this as LogState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is LogState&&const DeepCollectionEquality().equals(other.lines, lines)&&const DeepCollectionEquality().equals(other.files, files)&&(identical(other.file, file) || other.file == file)&&(identical(other.isLive, isLive) || other.isLive == isLive)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.isDownloading, isDownloading) || other.isDownloading == isDownloading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(lines),const DeepCollectionEquality().hash(files),file,isLive,problem,isDownloading);

@override
String toString() {
  return 'LogState(lines: $lines, files: $files, file: $file, isLive: $isLive, problem: $problem, isDownloading: $isDownloading)';
}


}

/// @nodoc
abstract mixin class $LogStateCopyWith<$Res>  {
  factory $LogStateCopyWith(LogState value, $Res Function(LogState) _then) = _$LogStateCopyWithImpl;
@useResult
$Res call({
 List<LogLine> lines, List<String> files, String? file, bool isLive, String? problem, bool isDownloading
});




}
/// @nodoc
class _$LogStateCopyWithImpl<$Res>
    implements $LogStateCopyWith<$Res> {
  _$LogStateCopyWithImpl(this._self, this._then);

  final LogState _self;
  final $Res Function(LogState) _then;

/// Create a copy of LogState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? lines = null,Object? files = null,Object? file = freezed,Object? isLive = null,Object? problem = freezed,Object? isDownloading = null,}) {
  return _then(_self.copyWith(
lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<LogLine>,files: null == files ? _self.files : files // ignore: cast_nullable_to_non_nullable
as List<String>,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as String?,isLive: null == isLive ? _self.isLive : isLive // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,isDownloading: null == isDownloading ? _self.isDownloading : isDownloading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [LogState].
extension LogStatePatterns on LogState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _LogState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _LogState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _LogState value)  $default,){
final _that = this;
switch (_that) {
case _LogState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _LogState value)?  $default,){
final _that = this;
switch (_that) {
case _LogState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<LogLine> lines,  List<String> files,  String? file,  bool isLive,  String? problem,  bool isDownloading)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _LogState() when $default != null:
return $default(_that.lines,_that.files,_that.file,_that.isLive,_that.problem,_that.isDownloading);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<LogLine> lines,  List<String> files,  String? file,  bool isLive,  String? problem,  bool isDownloading)  $default,) {final _that = this;
switch (_that) {
case _LogState():
return $default(_that.lines,_that.files,_that.file,_that.isLive,_that.problem,_that.isDownloading);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<LogLine> lines,  List<String> files,  String? file,  bool isLive,  String? problem,  bool isDownloading)?  $default,) {final _that = this;
switch (_that) {
case _LogState() when $default != null:
return $default(_that.lines,_that.files,_that.file,_that.isLive,_that.problem,_that.isDownloading);case _:
  return null;

}
}

}

/// @nodoc


class _LogState implements LogState {
  const _LogState({final  List<LogLine> lines = const <LogLine>[], final  List<String> files = const <String>[], this.file, this.isLive = false, this.problem, this.isDownloading = false}): _lines = lines,_files = files;
  

/// The latest [LogViewModel.maxLines], oldest first.
 final  List<LogLine> _lines;
/// The latest [LogViewModel.maxLines], oldest first.
@override@JsonKey() List<LogLine> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

/// Log files that the service writes itself.
 final  List<String> _files;
/// Log files that the service writes itself.
@override@JsonKey() List<String> get files {
  if (_files is EqualUnmodifiableListView) return _files;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_files);
}

/// The one that is shown. Null for the server's own log.
@override final  String? file;
/// Whether new lines are arriving.
@override@JsonKey() final  bool isLive;
@override final  String? problem;
@override@JsonKey() final  bool isDownloading;

/// Create a copy of LogState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$LogStateCopyWith<_LogState> get copyWith => __$LogStateCopyWithImpl<_LogState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _LogState&&const DeepCollectionEquality().equals(other._lines, _lines)&&const DeepCollectionEquality().equals(other._files, _files)&&(identical(other.file, file) || other.file == file)&&(identical(other.isLive, isLive) || other.isLive == isLive)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.isDownloading, isDownloading) || other.isDownloading == isDownloading));
}


@override
int get hashCode => Object.hash(runtimeType,const DeepCollectionEquality().hash(_lines),const DeepCollectionEquality().hash(_files),file,isLive,problem,isDownloading);

@override
String toString() {
  return 'LogState(lines: $lines, files: $files, file: $file, isLive: $isLive, problem: $problem, isDownloading: $isDownloading)';
}


}

/// @nodoc
abstract mixin class _$LogStateCopyWith<$Res> implements $LogStateCopyWith<$Res> {
  factory _$LogStateCopyWith(_LogState value, $Res Function(_LogState) _then) = __$LogStateCopyWithImpl;
@override @useResult
$Res call({
 List<LogLine> lines, List<String> files, String? file, bool isLive, String? problem, bool isDownloading
});




}
/// @nodoc
class __$LogStateCopyWithImpl<$Res>
    implements _$LogStateCopyWith<$Res> {
  __$LogStateCopyWithImpl(this._self, this._then);

  final _LogState _self;
  final $Res Function(_LogState) _then;

/// Create a copy of LogState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? lines = null,Object? files = null,Object? file = freezed,Object? isLive = null,Object? problem = freezed,Object? isDownloading = null,}) {
  return _then(_LogState(
lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<LogLine>,files: null == files ? _self._files : files // ignore: cast_nullable_to_non_nullable
as List<String>,file: freezed == file ? _self.file : file // ignore: cast_nullable_to_non_nullable
as String?,isLive: null == isLive ? _self.isLive : isLive // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,isDownloading: null == isDownloading ? _self.isDownloading : isDownloading // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
