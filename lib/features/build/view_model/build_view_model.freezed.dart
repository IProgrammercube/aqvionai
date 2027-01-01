// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'build_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BuildJob {

 BuildPlan get plan;/// Index of the step that runs, or that failed.
 int get step;/// What does the steps, for the user to read.
 List<JobCommand> get commands; List<String> get lines; JobOutcome get outcome;/// Why it failed.
 String? get message;/// Whether the image was started and has answered.
 bool get isTestPassed;/// The HTTP status of its answer.
 int? get testAnswer;/// What the server said during the test.
 List<String> get testLines;/// Whether a login was refused.
 bool get needsLogin;/// Whether the registry already has this version.
 bool get versionExists;/// Whether it can be started again as it was.
 bool get canRetry;
/// Create a copy of BuildJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BuildJobCopyWith<BuildJob> get copyWith => _$BuildJobCopyWithImpl<BuildJob>(this as BuildJob, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BuildJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other.commands, commands)&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&(identical(other.isTestPassed, isTestPassed) || other.isTestPassed == isTestPassed)&&(identical(other.testAnswer, testAnswer) || other.testAnswer == testAnswer)&&const DeepCollectionEquality().equals(other.testLines, testLines)&&(identical(other.needsLogin, needsLogin) || other.needsLogin == needsLogin)&&(identical(other.versionExists, versionExists) || other.versionExists == versionExists)&&(identical(other.canRetry, canRetry) || other.canRetry == canRetry));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(commands),const DeepCollectionEquality().hash(lines),outcome,message,isTestPassed,testAnswer,const DeepCollectionEquality().hash(testLines),needsLogin,versionExists,canRetry);

@override
String toString() {
  return 'BuildJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, isTestPassed: $isTestPassed, testAnswer: $testAnswer, testLines: $testLines, needsLogin: $needsLogin, versionExists: $versionExists, canRetry: $canRetry)';
}


}

/// @nodoc
abstract mixin class $BuildJobCopyWith<$Res>  {
  factory $BuildJobCopyWith(BuildJob value, $Res Function(BuildJob) _then) = _$BuildJobCopyWithImpl;
@useResult
$Res call({
 BuildPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, bool isTestPassed, int? testAnswer, List<String> testLines, bool needsLogin, bool versionExists, bool canRetry
});




}
/// @nodoc
class _$BuildJobCopyWithImpl<$Res>
    implements $BuildJobCopyWith<$Res> {
  _$BuildJobCopyWithImpl(this._self, this._then);

  final BuildJob _self;
  final $Res Function(BuildJob) _then;

/// Create a copy of BuildJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? isTestPassed = null,Object? testAnswer = freezed,Object? testLines = null,Object? needsLogin = null,Object? versionExists = null,Object? canRetry = null,}) {
  return _then(_self.copyWith(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as BuildPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self.commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,isTestPassed: null == isTestPassed ? _self.isTestPassed : isTestPassed // ignore: cast_nullable_to_non_nullable
as bool,testAnswer: freezed == testAnswer ? _self.testAnswer : testAnswer // ignore: cast_nullable_to_non_nullable
as int?,testLines: null == testLines ? _self.testLines : testLines // ignore: cast_nullable_to_non_nullable
as List<String>,needsLogin: null == needsLogin ? _self.needsLogin : needsLogin // ignore: cast_nullable_to_non_nullable
as bool,versionExists: null == versionExists ? _self.versionExists : versionExists // ignore: cast_nullable_to_non_nullable
as bool,canRetry: null == canRetry ? _self.canRetry : canRetry // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [BuildJob].
extension BuildJobPatterns on BuildJob {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BuildJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BuildJob() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BuildJob value)  $default,){
final _that = this;
switch (_that) {
case _BuildJob():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BuildJob value)?  $default,){
final _that = this;
switch (_that) {
case _BuildJob() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( BuildPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  bool isTestPassed,  int? testAnswer,  List<String> testLines,  bool needsLogin,  bool versionExists,  bool canRetry)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BuildJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.isTestPassed,_that.testAnswer,_that.testLines,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( BuildPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  bool isTestPassed,  int? testAnswer,  List<String> testLines,  bool needsLogin,  bool versionExists,  bool canRetry)  $default,) {final _that = this;
switch (_that) {
case _BuildJob():
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.isTestPassed,_that.testAnswer,_that.testLines,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( BuildPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  bool isTestPassed,  int? testAnswer,  List<String> testLines,  bool needsLogin,  bool versionExists,  bool canRetry)?  $default,) {final _that = this;
switch (_that) {
case _BuildJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.isTestPassed,_that.testAnswer,_that.testLines,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
  return null;

}
}

}

/// @nodoc


class _BuildJob implements BuildJob {
  const _BuildJob({required this.plan, this.step = -1, final  List<JobCommand> commands = const <JobCommand>[], final  List<String> lines = const <String>[], this.outcome = JobOutcome.running, this.message, this.isTestPassed = false, this.testAnswer, final  List<String> testLines = const <String>[], this.needsLogin = false, this.versionExists = false, this.canRetry = false}): _commands = commands,_lines = lines,_testLines = testLines;
  

@override final  BuildPlan plan;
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
/// Whether the image was started and has answered.
@override@JsonKey() final  bool isTestPassed;
/// The HTTP status of its answer.
@override final  int? testAnswer;
/// What the server said during the test.
 final  List<String> _testLines;
/// What the server said during the test.
@override@JsonKey() List<String> get testLines {
  if (_testLines is EqualUnmodifiableListView) return _testLines;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_testLines);
}

/// Whether a login was refused.
@override@JsonKey() final  bool needsLogin;
/// Whether the registry already has this version.
@override@JsonKey() final  bool versionExists;
/// Whether it can be started again as it was.
@override@JsonKey() final  bool canRetry;

/// Create a copy of BuildJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BuildJobCopyWith<_BuildJob> get copyWith => __$BuildJobCopyWithImpl<_BuildJob>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BuildJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other._commands, _commands)&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&(identical(other.isTestPassed, isTestPassed) || other.isTestPassed == isTestPassed)&&(identical(other.testAnswer, testAnswer) || other.testAnswer == testAnswer)&&const DeepCollectionEquality().equals(other._testLines, _testLines)&&(identical(other.needsLogin, needsLogin) || other.needsLogin == needsLogin)&&(identical(other.versionExists, versionExists) || other.versionExists == versionExists)&&(identical(other.canRetry, canRetry) || other.canRetry == canRetry));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(_commands),const DeepCollectionEquality().hash(_lines),outcome,message,isTestPassed,testAnswer,const DeepCollectionEquality().hash(_testLines),needsLogin,versionExists,canRetry);

@override
String toString() {
  return 'BuildJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, isTestPassed: $isTestPassed, testAnswer: $testAnswer, testLines: $testLines, needsLogin: $needsLogin, versionExists: $versionExists, canRetry: $canRetry)';
}


}

/// @nodoc
abstract mixin class _$BuildJobCopyWith<$Res> implements $BuildJobCopyWith<$Res> {
  factory _$BuildJobCopyWith(_BuildJob value, $Res Function(_BuildJob) _then) = __$BuildJobCopyWithImpl;
@override @useResult
$Res call({
 BuildPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, bool isTestPassed, int? testAnswer, List<String> testLines, bool needsLogin, bool versionExists, bool canRetry
});




}
/// @nodoc
class __$BuildJobCopyWithImpl<$Res>
    implements _$BuildJobCopyWith<$Res> {
  __$BuildJobCopyWithImpl(this._self, this._then);

  final _BuildJob _self;
  final $Res Function(_BuildJob) _then;

/// Create a copy of BuildJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? isTestPassed = null,Object? testAnswer = freezed,Object? testLines = null,Object? needsLogin = null,Object? versionExists = null,Object? canRetry = null,}) {
  return _then(_BuildJob(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as BuildPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self._commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,isTestPassed: null == isTestPassed ? _self.isTestPassed : isTestPassed // ignore: cast_nullable_to_non_nullable
as bool,testAnswer: freezed == testAnswer ? _self.testAnswer : testAnswer // ignore: cast_nullable_to_non_nullable
as int?,testLines: null == testLines ? _self._testLines : testLines // ignore: cast_nullable_to_non_nullable
as List<String>,needsLogin: null == needsLogin ? _self.needsLogin : needsLogin // ignore: cast_nullable_to_non_nullable
as bool,versionExists: null == versionExists ? _self.versionExists : versionExists // ignore: cast_nullable_to_non_nullable
as bool,canRetry: null == canRetry ? _self.canRetry : canRetry // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$BuildState {

 ConnectionStatus get status; ConnectionNotice? get notice;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;/// Whether the user must choose a key file before connecting.
 bool get needsKey;/// The user and host connected to. Empty before the first connection.
 String get login;/// Whether the server has been looked at, and what it lacks.
 bool get isReady; BuildIssue? get issue;/// Why the server could not be looked at.
 String? get problem;/// The code that was checked last.
 CheckedCode? get code; BuildJob? get job;/// What the server already has of the image of [job], and whether it has
/// been looked at.
 DeployedImage? get deployed; bool get isLookedUp;/// What became of logins that the user typed.
 List<String> get loginNotes;
/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BuildStateCopyWith<BuildState> get copyWith => _$BuildStateCopyWithImpl<BuildState>(this as BuildState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BuildState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.isReady, isReady) || other.isReady == isReady)&&(identical(other.issue, issue) || other.issue == issue)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.code, code) || other.code == code)&&(identical(other.job, job) || other.job == job)&&(identical(other.deployed, deployed) || other.deployed == deployed)&&(identical(other.isLookedUp, isLookedUp) || other.isLookedUp == isLookedUp)&&const DeepCollectionEquality().equals(other.loginNotes, loginNotes));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,isReady,issue,problem,code,job,deployed,isLookedUp,const DeepCollectionEquality().hash(loginNotes));

@override
String toString() {
  return 'BuildState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, isReady: $isReady, issue: $issue, problem: $problem, code: $code, job: $job, deployed: $deployed, isLookedUp: $isLookedUp, loginNotes: $loginNotes)';
}


}

/// @nodoc
abstract mixin class $BuildStateCopyWith<$Res>  {
  factory $BuildStateCopyWith(BuildState value, $Res Function(BuildState) _then) = _$BuildStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, bool isReady, BuildIssue? issue, String? problem, CheckedCode? code, BuildJob? job, DeployedImage? deployed, bool isLookedUp, List<String> loginNotes
});


$BuildJobCopyWith<$Res>? get job;

}
/// @nodoc
class _$BuildStateCopyWithImpl<$Res>
    implements $BuildStateCopyWith<$Res> {
  _$BuildStateCopyWithImpl(this._self, this._then);

  final BuildState _self;
  final $Res Function(BuildState) _then;

/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? isReady = null,Object? issue = freezed,Object? problem = freezed,Object? code = freezed,Object? job = freezed,Object? deployed = freezed,Object? isLookedUp = null,Object? loginNotes = null,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,isReady: null == isReady ? _self.isReady : isReady // ignore: cast_nullable_to_non_nullable
as bool,issue: freezed == issue ? _self.issue : issue // ignore: cast_nullable_to_non_nullable
as BuildIssue?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as CheckedCode?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as BuildJob?,deployed: freezed == deployed ? _self.deployed : deployed // ignore: cast_nullable_to_non_nullable
as DeployedImage?,isLookedUp: null == isLookedUp ? _self.isLookedUp : isLookedUp // ignore: cast_nullable_to_non_nullable
as bool,loginNotes: null == loginNotes ? _self.loginNotes : loginNotes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BuildJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $BuildJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// Adds pattern-matching-related methods to [BuildState].
extension BuildStatePatterns on BuildState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _BuildState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _BuildState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _BuildState value)  $default,){
final _that = this;
switch (_that) {
case _BuildState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _BuildState value)?  $default,){
final _that = this;
switch (_that) {
case _BuildState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  BuildIssue? issue,  String? problem,  CheckedCode? code,  BuildJob? job,  DeployedImage? deployed,  bool isLookedUp,  List<String> loginNotes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _BuildState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.code,_that.job,_that.deployed,_that.isLookedUp,_that.loginNotes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  BuildIssue? issue,  String? problem,  CheckedCode? code,  BuildJob? job,  DeployedImage? deployed,  bool isLookedUp,  List<String> loginNotes)  $default,) {final _that = this;
switch (_that) {
case _BuildState():
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.code,_that.job,_that.deployed,_that.isLookedUp,_that.loginNotes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  BuildIssue? issue,  String? problem,  CheckedCode? code,  BuildJob? job,  DeployedImage? deployed,  bool isLookedUp,  List<String> loginNotes)?  $default,) {final _that = this;
switch (_that) {
case _BuildState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.code,_that.job,_that.deployed,_that.isLookedUp,_that.loginNotes);case _:
  return null;

}
}

}

/// @nodoc


class _BuildState extends BuildState {
  const _BuildState({this.status = ConnectionStatus.disconnected, this.notice, this.changedFingerprint, this.needsKey = false, this.login = '', this.isReady = false, this.issue, this.problem, this.code, this.job, this.deployed, this.isLookedUp = false, final  List<String> loginNotes = const <String>[]}): _loginNotes = loginNotes,super._();
  

@override@JsonKey() final  ConnectionStatus status;
@override final  ConnectionNotice? notice;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;
/// Whether the user must choose a key file before connecting.
@override@JsonKey() final  bool needsKey;
/// The user and host connected to. Empty before the first connection.
@override@JsonKey() final  String login;
/// Whether the server has been looked at, and what it lacks.
@override@JsonKey() final  bool isReady;
@override final  BuildIssue? issue;
/// Why the server could not be looked at.
@override final  String? problem;
/// The code that was checked last.
@override final  CheckedCode? code;
@override final  BuildJob? job;
/// What the server already has of the image of [job], and whether it has
/// been looked at.
@override final  DeployedImage? deployed;
@override@JsonKey() final  bool isLookedUp;
/// What became of logins that the user typed.
 final  List<String> _loginNotes;
/// What became of logins that the user typed.
@override@JsonKey() List<String> get loginNotes {
  if (_loginNotes is EqualUnmodifiableListView) return _loginNotes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_loginNotes);
}


/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$BuildStateCopyWith<_BuildState> get copyWith => __$BuildStateCopyWithImpl<_BuildState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _BuildState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.isReady, isReady) || other.isReady == isReady)&&(identical(other.issue, issue) || other.issue == issue)&&(identical(other.problem, problem) || other.problem == problem)&&(identical(other.code, code) || other.code == code)&&(identical(other.job, job) || other.job == job)&&(identical(other.deployed, deployed) || other.deployed == deployed)&&(identical(other.isLookedUp, isLookedUp) || other.isLookedUp == isLookedUp)&&const DeepCollectionEquality().equals(other._loginNotes, _loginNotes));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,isReady,issue,problem,code,job,deployed,isLookedUp,const DeepCollectionEquality().hash(_loginNotes));

@override
String toString() {
  return 'BuildState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, isReady: $isReady, issue: $issue, problem: $problem, code: $code, job: $job, deployed: $deployed, isLookedUp: $isLookedUp, loginNotes: $loginNotes)';
}


}

/// @nodoc
abstract mixin class _$BuildStateCopyWith<$Res> implements $BuildStateCopyWith<$Res> {
  factory _$BuildStateCopyWith(_BuildState value, $Res Function(_BuildState) _then) = __$BuildStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, bool isReady, BuildIssue? issue, String? problem, CheckedCode? code, BuildJob? job, DeployedImage? deployed, bool isLookedUp, List<String> loginNotes
});


@override $BuildJobCopyWith<$Res>? get job;

}
/// @nodoc
class __$BuildStateCopyWithImpl<$Res>
    implements _$BuildStateCopyWith<$Res> {
  __$BuildStateCopyWithImpl(this._self, this._then);

  final _BuildState _self;
  final $Res Function(_BuildState) _then;

/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? isReady = null,Object? issue = freezed,Object? problem = freezed,Object? code = freezed,Object? job = freezed,Object? deployed = freezed,Object? isLookedUp = null,Object? loginNotes = null,}) {
  return _then(_BuildState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,isReady: null == isReady ? _self.isReady : isReady // ignore: cast_nullable_to_non_nullable
as bool,issue: freezed == issue ? _self.issue : issue // ignore: cast_nullable_to_non_nullable
as BuildIssue?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as CheckedCode?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as BuildJob?,deployed: freezed == deployed ? _self.deployed : deployed // ignore: cast_nullable_to_non_nullable
as DeployedImage?,isLookedUp: null == isLookedUp ? _self.isLookedUp : isLookedUp // ignore: cast_nullable_to_non_nullable
as bool,loginNotes: null == loginNotes ? _self._loginNotes : loginNotes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of BuildState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$BuildJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $BuildJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}

// dart format on
