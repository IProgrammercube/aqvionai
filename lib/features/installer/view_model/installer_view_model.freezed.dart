// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'installer_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$InstallJob {

 JobPlan get plan;/// Index of the step that runs, or that failed. Before the first it is -1.
 int get step;/// The latest output.
 List<String> get lines; JobOutcome get outcome;/// Why it failed.
 String? get message;/// What to tell the user once it has worked, such as where it is.
 List<({String title, String text})> get results;
/// Create a copy of InstallJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InstallJobCopyWith<InstallJob> get copyWith => _$InstallJobCopyWithImpl<InstallJob>(this as InstallJob, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InstallJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other.results, results));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(lines),outcome,message,const DeepCollectionEquality().hash(results));

@override
String toString() {
  return 'InstallJob(plan: $plan, step: $step, lines: $lines, outcome: $outcome, message: $message, results: $results)';
}


}

/// @nodoc
abstract mixin class $InstallJobCopyWith<$Res>  {
  factory $InstallJobCopyWith(InstallJob value, $Res Function(InstallJob) _then) = _$InstallJobCopyWithImpl;
@useResult
$Res call({
 JobPlan plan, int step, List<String> lines, JobOutcome outcome, String? message, List<({String title, String text})> results
});




}
/// @nodoc
class _$InstallJobCopyWithImpl<$Res>
    implements $InstallJobCopyWith<$Res> {
  _$InstallJobCopyWithImpl(this._self, this._then);

  final InstallJob _self;
  final $Res Function(InstallJob) _then;

/// Create a copy of InstallJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? step = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? results = null,}) {
  return _then(_self.copyWith(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as JobPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,results: null == results ? _self.results : results // ignore: cast_nullable_to_non_nullable
as List<({String title, String text})>,
  ));
}

}


/// Adds pattern-matching-related methods to [InstallJob].
extension InstallJobPatterns on InstallJob {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InstallJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InstallJob() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InstallJob value)  $default,){
final _that = this;
switch (_that) {
case _InstallJob():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InstallJob value)?  $default,){
final _that = this;
switch (_that) {
case _InstallJob() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( JobPlan plan,  int step,  List<String> lines,  JobOutcome outcome,  String? message,  List<({String title, String text})> results)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InstallJob() when $default != null:
return $default(_that.plan,_that.step,_that.lines,_that.outcome,_that.message,_that.results);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( JobPlan plan,  int step,  List<String> lines,  JobOutcome outcome,  String? message,  List<({String title, String text})> results)  $default,) {final _that = this;
switch (_that) {
case _InstallJob():
return $default(_that.plan,_that.step,_that.lines,_that.outcome,_that.message,_that.results);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( JobPlan plan,  int step,  List<String> lines,  JobOutcome outcome,  String? message,  List<({String title, String text})> results)?  $default,) {final _that = this;
switch (_that) {
case _InstallJob() when $default != null:
return $default(_that.plan,_that.step,_that.lines,_that.outcome,_that.message,_that.results);case _:
  return null;

}
}

}

/// @nodoc


class _InstallJob extends InstallJob {
  const _InstallJob({required this.plan, this.step = -1, final  List<String> lines = const <String>[], this.outcome = JobOutcome.running, this.message, final  List<({String title, String text})> results = const <({String title, String text})>[]}): _lines = lines,_results = results,super._();
  

@override final  JobPlan plan;
/// Index of the step that runs, or that failed. Before the first it is -1.
@override@JsonKey() final  int step;
/// The latest output.
 final  List<String> _lines;
/// The latest output.
@override@JsonKey() List<String> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

@override@JsonKey() final  JobOutcome outcome;
/// Why it failed.
@override final  String? message;
/// What to tell the user once it has worked, such as where it is.
 final  List<({String title, String text})> _results;
/// What to tell the user once it has worked, such as where it is.
@override@JsonKey() List<({String title, String text})> get results {
  if (_results is EqualUnmodifiableListView) return _results;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_results);
}


/// Create a copy of InstallJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InstallJobCopyWith<_InstallJob> get copyWith => __$InstallJobCopyWithImpl<_InstallJob>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InstallJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other._results, _results));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(_lines),outcome,message,const DeepCollectionEquality().hash(_results));

@override
String toString() {
  return 'InstallJob(plan: $plan, step: $step, lines: $lines, outcome: $outcome, message: $message, results: $results)';
}


}

/// @nodoc
abstract mixin class _$InstallJobCopyWith<$Res> implements $InstallJobCopyWith<$Res> {
  factory _$InstallJobCopyWith(_InstallJob value, $Res Function(_InstallJob) _then) = __$InstallJobCopyWithImpl;
@override @useResult
$Res call({
 JobPlan plan, int step, List<String> lines, JobOutcome outcome, String? message, List<({String title, String text})> results
});




}
/// @nodoc
class __$InstallJobCopyWithImpl<$Res>
    implements _$InstallJobCopyWith<$Res> {
  __$InstallJobCopyWithImpl(this._self, this._then);

  final _InstallJob _self;
  final $Res Function(_InstallJob) _then;

/// Create a copy of InstallJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? step = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? results = null,}) {
  return _then(_InstallJob(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as JobPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,results: null == results ? _self._results : results // ignore: cast_nullable_to_non_nullable
as List<({String title, String text})>,
  ));
}


}

/// @nodoc
mixin _$InstallerState {

 ConnectionStatus get status; ConnectionNotice? get notice;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;/// Whether the user must choose a key file before connecting.
 bool get needsKey;/// The user and host connected to. Empty before the first connection.
 String get login;/// Null until the server has been checked.
 ServerInfo? get info; bool get isChecking;/// Why the last check failed.
 String? get problem;/// The running or the last job.
 InstallJob? get job;
/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$InstallerStateCopyWith<InstallerState> get copyWith => _$InstallerStateCopyWithImpl<InstallerState>(this as InstallerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is InstallerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.info, info) || other.info == info)&&(identical(other.isChecking, isChecking) || other.isChecking == isChecking)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,info,isChecking,problem,job);

@override
String toString() {
  return 'InstallerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, info: $info, isChecking: $isChecking, problem: $problem, job: $job)';
}


}

/// @nodoc
abstract mixin class $InstallerStateCopyWith<$Res>  {
  factory $InstallerStateCopyWith(InstallerState value, $Res Function(InstallerState) _then) = _$InstallerStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, ServerInfo? info, bool isChecking, String? problem, InstallJob? job
});


$InstallJobCopyWith<$Res>? get job;

}
/// @nodoc
class _$InstallerStateCopyWithImpl<$Res>
    implements $InstallerStateCopyWith<$Res> {
  _$InstallerStateCopyWithImpl(this._self, this._then);

  final InstallerState _self;
  final $Res Function(InstallerState) _then;

/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? info = freezed,Object? isChecking = null,Object? problem = freezed,Object? job = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,info: freezed == info ? _self.info : info // ignore: cast_nullable_to_non_nullable
as ServerInfo?,isChecking: null == isChecking ? _self.isChecking : isChecking // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as InstallJob?,
  ));
}
/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InstallJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $InstallJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// Adds pattern-matching-related methods to [InstallerState].
extension InstallerStatePatterns on InstallerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _InstallerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _InstallerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _InstallerState value)  $default,){
final _that = this;
switch (_that) {
case _InstallerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _InstallerState value)?  $default,){
final _that = this;
switch (_that) {
case _InstallerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  ServerInfo? info,  bool isChecking,  String? problem,  InstallJob? job)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _InstallerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.info,_that.isChecking,_that.problem,_that.job);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  ServerInfo? info,  bool isChecking,  String? problem,  InstallJob? job)  $default,) {final _that = this;
switch (_that) {
case _InstallerState():
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.info,_that.isChecking,_that.problem,_that.job);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  ServerInfo? info,  bool isChecking,  String? problem,  InstallJob? job)?  $default,) {final _that = this;
switch (_that) {
case _InstallerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.info,_that.isChecking,_that.problem,_that.job);case _:
  return null;

}
}

}

/// @nodoc


class _InstallerState implements InstallerState {
  const _InstallerState({this.status = ConnectionStatus.disconnected, this.notice, this.changedFingerprint, this.needsKey = false, this.login = '', this.info, this.isChecking = false, this.problem, this.job});
  

@override@JsonKey() final  ConnectionStatus status;
@override final  ConnectionNotice? notice;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;
/// Whether the user must choose a key file before connecting.
@override@JsonKey() final  bool needsKey;
/// The user and host connected to. Empty before the first connection.
@override@JsonKey() final  String login;
/// Null until the server has been checked.
@override final  ServerInfo? info;
@override@JsonKey() final  bool isChecking;
/// Why the last check failed.
@override final  String? problem;
/// The running or the last job.
@override final  InstallJob? job;

/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$InstallerStateCopyWith<_InstallerState> get copyWith => __$InstallerStateCopyWithImpl<_InstallerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _InstallerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.info, info) || other.info == info)&&(identical(other.isChecking, isChecking) || other.isChecking == isChecking)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,info,isChecking,problem,job);

@override
String toString() {
  return 'InstallerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, info: $info, isChecking: $isChecking, problem: $problem, job: $job)';
}


}

/// @nodoc
abstract mixin class _$InstallerStateCopyWith<$Res> implements $InstallerStateCopyWith<$Res> {
  factory _$InstallerStateCopyWith(_InstallerState value, $Res Function(_InstallerState) _then) = __$InstallerStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, ServerInfo? info, bool isChecking, String? problem, InstallJob? job
});


@override $InstallJobCopyWith<$Res>? get job;

}
/// @nodoc
class __$InstallerStateCopyWithImpl<$Res>
    implements _$InstallerStateCopyWith<$Res> {
  __$InstallerStateCopyWithImpl(this._self, this._then);

  final _InstallerState _self;
  final $Res Function(_InstallerState) _then;

/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? info = freezed,Object? isChecking = null,Object? problem = freezed,Object? job = freezed,}) {
  return _then(_InstallerState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,info: freezed == info ? _self.info : info // ignore: cast_nullable_to_non_nullable
as ServerInfo?,isChecking: null == isChecking ? _self.isChecking : isChecking // ignore: cast_nullable_to_non_nullable
as bool,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as InstallJob?,
  ));
}

/// Create a copy of InstallerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$InstallJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $InstallJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}

// dart format on
