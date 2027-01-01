// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'docker_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$DeployJob {

 DeployPlan get plan;/// Index of the step that runs, or that failed.
 int get step;/// What does the steps, for the user to read.
 List<JobCommand> get commands; List<String> get lines; JobOutcome get outcome;/// Why it failed.
 String? get message;/// Where the container can be reached.
 ({String title, String text})? get result;/// Set if it can go on with another login.
 LoginRequest? get loginRequest;/// What became of a login that the user typed.
 String? get loginNote;
/// Create a copy of DeployJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DeployJobCopyWith<DeployJob> get copyWith => _$DeployJobCopyWithImpl<DeployJob>(this as DeployJob, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DeployJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other.commands, commands)&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&(identical(other.result, result) || other.result == result)&&(identical(other.loginRequest, loginRequest) || other.loginRequest == loginRequest)&&(identical(other.loginNote, loginNote) || other.loginNote == loginNote));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(commands),const DeepCollectionEquality().hash(lines),outcome,message,result,loginRequest,loginNote);

@override
String toString() {
  return 'DeployJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, result: $result, loginRequest: $loginRequest, loginNote: $loginNote)';
}


}

/// @nodoc
abstract mixin class $DeployJobCopyWith<$Res>  {
  factory $DeployJobCopyWith(DeployJob value, $Res Function(DeployJob) _then) = _$DeployJobCopyWithImpl;
@useResult
$Res call({
 DeployPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, ({String title, String text})? result, LoginRequest? loginRequest, String? loginNote
});




}
/// @nodoc
class _$DeployJobCopyWithImpl<$Res>
    implements $DeployJobCopyWith<$Res> {
  _$DeployJobCopyWithImpl(this._self, this._then);

  final DeployJob _self;
  final $Res Function(DeployJob) _then;

/// Create a copy of DeployJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? result = freezed,Object? loginRequest = freezed,Object? loginNote = freezed,}) {
  return _then(_self.copyWith(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as DeployPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self.commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as ({String title, String text})?,loginRequest: freezed == loginRequest ? _self.loginRequest : loginRequest // ignore: cast_nullable_to_non_nullable
as LoginRequest?,loginNote: freezed == loginNote ? _self.loginNote : loginNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [DeployJob].
extension DeployJobPatterns on DeployJob {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DeployJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DeployJob() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DeployJob value)  $default,){
final _that = this;
switch (_that) {
case _DeployJob():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DeployJob value)?  $default,){
final _that = this;
switch (_that) {
case _DeployJob() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( DeployPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  ({String title, String text})? result,  LoginRequest? loginRequest,  String? loginNote)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DeployJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.result,_that.loginRequest,_that.loginNote);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( DeployPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  ({String title, String text})? result,  LoginRequest? loginRequest,  String? loginNote)  $default,) {final _that = this;
switch (_that) {
case _DeployJob():
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.result,_that.loginRequest,_that.loginNote);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( DeployPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  ({String title, String text})? result,  LoginRequest? loginRequest,  String? loginNote)?  $default,) {final _that = this;
switch (_that) {
case _DeployJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.result,_that.loginRequest,_that.loginNote);case _:
  return null;

}
}

}

/// @nodoc


class _DeployJob implements DeployJob {
  const _DeployJob({required this.plan, this.step = -1, final  List<JobCommand> commands = const <JobCommand>[], final  List<String> lines = const <String>[], this.outcome = JobOutcome.running, this.message, this.result, this.loginRequest, this.loginNote}): _commands = commands,_lines = lines;
  

@override final  DeployPlan plan;
/// Index of the step that runs, or that failed.
@override@JsonKey() final  int step;
/// What does the steps, for the user to read.
 final  List<JobCommand> _commands;
/// What does the steps, for the user to read.
@override@JsonKey() List<JobCommand> get commands {
  if (_commands is EqualUnmodifiableListView) return _commands;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_commands);
}

 final  List<String> _lines;
@override@JsonKey() List<String> get lines {
  if (_lines is EqualUnmodifiableListView) return _lines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_lines);
}

@override@JsonKey() final  JobOutcome outcome;
/// Why it failed.
@override final  String? message;
/// Where the container can be reached.
@override final  ({String title, String text})? result;
/// Set if it can go on with another login.
@override final  LoginRequest? loginRequest;
/// What became of a login that the user typed.
@override final  String? loginNote;

/// Create a copy of DeployJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DeployJobCopyWith<_DeployJob> get copyWith => __$DeployJobCopyWithImpl<_DeployJob>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DeployJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other._commands, _commands)&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&(identical(other.result, result) || other.result == result)&&(identical(other.loginRequest, loginRequest) || other.loginRequest == loginRequest)&&(identical(other.loginNote, loginNote) || other.loginNote == loginNote));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(_commands),const DeepCollectionEquality().hash(_lines),outcome,message,result,loginRequest,loginNote);

@override
String toString() {
  return 'DeployJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, result: $result, loginRequest: $loginRequest, loginNote: $loginNote)';
}


}

/// @nodoc
abstract mixin class _$DeployJobCopyWith<$Res> implements $DeployJobCopyWith<$Res> {
  factory _$DeployJobCopyWith(_DeployJob value, $Res Function(_DeployJob) _then) = __$DeployJobCopyWithImpl;
@override @useResult
$Res call({
 DeployPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, ({String title, String text})? result, LoginRequest? loginRequest, String? loginNote
});




}
/// @nodoc
class __$DeployJobCopyWithImpl<$Res>
    implements _$DeployJobCopyWith<$Res> {
  __$DeployJobCopyWithImpl(this._self, this._then);

  final _DeployJob _self;
  final $Res Function(_DeployJob) _then;

/// Create a copy of DeployJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? result = freezed,Object? loginRequest = freezed,Object? loginNote = freezed,}) {
  return _then(_DeployJob(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as DeployPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self._commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,result: freezed == result ? _self.result : result // ignore: cast_nullable_to_non_nullable
as ({String title, String text})?,loginRequest: freezed == loginRequest ? _self.loginRequest : loginRequest // ignore: cast_nullable_to_non_nullable
as LoginRequest?,loginNote: freezed == loginNote ? _self.loginNote : loginNote // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}


}

/// @nodoc
mixin _$DockerState {

 ConnectionStatus get status; ConnectionNotice? get notice;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;/// Whether the user must choose a key file before connecting.
 bool get needsKey;/// The user and host connected to. Empty before the first connection.
 String get login;/// Null until it has been read.
 DockerReading? get reading;/// Bytes that Docker needs on the disk. Null if not known.
 int? get diskUse; bool get canDeploy;/// Names of containers that are being changed.
 Set<String> get busy;/// Why the last reading failed.
 String? get problem; DeployJob? get job;
/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$DockerStateCopyWith<DockerState> get copyWith => _$DockerStateCopyWithImpl<DockerState>(this as DockerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is DockerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.reading, reading) || other.reading == reading)&&(identical(other.diskUse, diskUse) || other.diskUse == diskUse)&&(identical(other.canDeploy, canDeploy) || other.canDeploy == canDeploy)&&const DeepCollectionEquality().equals(other.busy, busy)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,reading,diskUse,canDeploy,const DeepCollectionEquality().hash(busy),problem,job);

@override
String toString() {
  return 'DockerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, reading: $reading, diskUse: $diskUse, canDeploy: $canDeploy, busy: $busy, problem: $problem, job: $job)';
}


}

/// @nodoc
abstract mixin class $DockerStateCopyWith<$Res>  {
  factory $DockerStateCopyWith(DockerState value, $Res Function(DockerState) _then) = _$DockerStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, DockerReading? reading, int? diskUse, bool canDeploy, Set<String> busy, String? problem, DeployJob? job
});


$DeployJobCopyWith<$Res>? get job;

}
/// @nodoc
class _$DockerStateCopyWithImpl<$Res>
    implements $DockerStateCopyWith<$Res> {
  _$DockerStateCopyWithImpl(this._self, this._then);

  final DockerState _self;
  final $Res Function(DockerState) _then;

/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? reading = freezed,Object? diskUse = freezed,Object? canDeploy = null,Object? busy = null,Object? problem = freezed,Object? job = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,reading: freezed == reading ? _self.reading : reading // ignore: cast_nullable_to_non_nullable
as DockerReading?,diskUse: freezed == diskUse ? _self.diskUse : diskUse // ignore: cast_nullable_to_non_nullable
as int?,canDeploy: null == canDeploy ? _self.canDeploy : canDeploy // ignore: cast_nullable_to_non_nullable
as bool,busy: null == busy ? _self.busy : busy // ignore: cast_nullable_to_non_nullable
as Set<String>,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as DeployJob?,
  ));
}
/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeployJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $DeployJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// Adds pattern-matching-related methods to [DockerState].
extension DockerStatePatterns on DockerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _DockerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _DockerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _DockerState value)  $default,){
final _that = this;
switch (_that) {
case _DockerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _DockerState value)?  $default,){
final _that = this;
switch (_that) {
case _DockerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  DockerReading? reading,  int? diskUse,  bool canDeploy,  Set<String> busy,  String? problem,  DeployJob? job)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _DockerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.reading,_that.diskUse,_that.canDeploy,_that.busy,_that.problem,_that.job);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  DockerReading? reading,  int? diskUse,  bool canDeploy,  Set<String> busy,  String? problem,  DeployJob? job)  $default,) {final _that = this;
switch (_that) {
case _DockerState():
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.reading,_that.diskUse,_that.canDeploy,_that.busy,_that.problem,_that.job);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  DockerReading? reading,  int? diskUse,  bool canDeploy,  Set<String> busy,  String? problem,  DeployJob? job)?  $default,) {final _that = this;
switch (_that) {
case _DockerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.reading,_that.diskUse,_that.canDeploy,_that.busy,_that.problem,_that.job);case _:
  return null;

}
}

}

/// @nodoc


class _DockerState extends DockerState {
  const _DockerState({this.status = ConnectionStatus.disconnected, this.notice, this.changedFingerprint, this.needsKey = false, this.login = '', this.reading, this.diskUse, this.canDeploy = false, final  Set<String> busy = const <String>{}, this.problem, this.job}): _busy = busy,super._();
  

@override@JsonKey() final  ConnectionStatus status;
@override final  ConnectionNotice? notice;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;
/// Whether the user must choose a key file before connecting.
@override@JsonKey() final  bool needsKey;
/// The user and host connected to. Empty before the first connection.
@override@JsonKey() final  String login;
/// Null until it has been read.
@override final  DockerReading? reading;
/// Bytes that Docker needs on the disk. Null if not known.
@override final  int? diskUse;
@override@JsonKey() final  bool canDeploy;
/// Names of containers that are being changed.
 final  Set<String> _busy;
/// Names of containers that are being changed.
@override@JsonKey() Set<String> get busy {
  if (_busy is EqualUnmodifiableSetView) return _busy;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableSetView(_busy);
}

/// Why the last reading failed.
@override final  String? problem;
@override final  DeployJob? job;

/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$DockerStateCopyWith<_DockerState> get copyWith => __$DockerStateCopyWithImpl<_DockerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _DockerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.reading, reading) || other.reading == reading)&&(identical(other.diskUse, diskUse) || other.diskUse == diskUse)&&(identical(other.canDeploy, canDeploy) || other.canDeploy == canDeploy)&&const DeepCollectionEquality().equals(other._busy, _busy)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.job, job) || other.job == job));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,reading,diskUse,canDeploy,const DeepCollectionEquality().hash(_busy),problem,job);

@override
String toString() {
  return 'DockerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, reading: $reading, diskUse: $diskUse, canDeploy: $canDeploy, busy: $busy, problem: $problem, job: $job)';
}


}

/// @nodoc
abstract mixin class _$DockerStateCopyWith<$Res> implements $DockerStateCopyWith<$Res> {
  factory _$DockerStateCopyWith(_DockerState value, $Res Function(_DockerState) _then) = __$DockerStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, DockerReading? reading, int? diskUse, bool canDeploy, Set<String> busy, String? problem, DeployJob? job
});


@override $DeployJobCopyWith<$Res>? get job;

}
/// @nodoc
class __$DockerStateCopyWithImpl<$Res>
    implements _$DockerStateCopyWith<$Res> {
  __$DockerStateCopyWithImpl(this._self, this._then);

  final _DockerState _self;
  final $Res Function(_DockerState) _then;

/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? reading = freezed,Object? diskUse = freezed,Object? canDeploy = null,Object? busy = null,Object? problem = freezed,Object? job = freezed,}) {
  return _then(_DockerState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,reading: freezed == reading ? _self.reading : reading // ignore: cast_nullable_to_non_nullable
as DockerReading?,diskUse: freezed == diskUse ? _self.diskUse : diskUse // ignore: cast_nullable_to_non_nullable
as int?,canDeploy: null == canDeploy ? _self.canDeploy : canDeploy // ignore: cast_nullable_to_non_nullable
as bool,busy: null == busy ? _self._busy : busy // ignore: cast_nullable_to_non_nullable
as Set<String>,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as DeployJob?,
  ));
}

/// Create a copy of DockerState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$DeployJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $DeployJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}

// dart format on
