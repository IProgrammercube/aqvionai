// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'stack_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$StackJob {

 StackPlan get plan;/// Index of the step that runs, or that failed.
 int get step; List<JobCommand> get commands; List<String> get lines; JobOutcome get outcome;/// Why it failed.
 String? get message;/// The HTTP status that each service has answered with.
 Map<String, int> get answers; List<ServiceAddress> get addresses;/// Whether a login was refused.
 bool get needsLogin;/// Whether the registry already has one of the versions.
 bool get versionExists; bool get canRetry;
/// Create a copy of StackJob
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StackJobCopyWith<StackJob> get copyWith => _$StackJobCopyWithImpl<StackJob>(this as StackJob, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StackJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other.commands, commands)&&const DeepCollectionEquality().equals(other.lines, lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other.answers, answers)&&const DeepCollectionEquality().equals(other.addresses, addresses)&&(identical(other.needsLogin, needsLogin) || other.needsLogin == needsLogin)&&(identical(other.versionExists, versionExists) || other.versionExists == versionExists)&&(identical(other.canRetry, canRetry) || other.canRetry == canRetry));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(commands),const DeepCollectionEquality().hash(lines),outcome,message,const DeepCollectionEquality().hash(answers),const DeepCollectionEquality().hash(addresses),needsLogin,versionExists,canRetry);

@override
String toString() {
  return 'StackJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, answers: $answers, addresses: $addresses, needsLogin: $needsLogin, versionExists: $versionExists, canRetry: $canRetry)';
}


}

/// @nodoc
abstract mixin class $StackJobCopyWith<$Res>  {
  factory $StackJobCopyWith(StackJob value, $Res Function(StackJob) _then) = _$StackJobCopyWithImpl;
@useResult
$Res call({
 StackPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, Map<String, int> answers, List<ServiceAddress> addresses, bool needsLogin, bool versionExists, bool canRetry
});




}
/// @nodoc
class _$StackJobCopyWithImpl<$Res>
    implements $StackJobCopyWith<$Res> {
  _$StackJobCopyWithImpl(this._self, this._then);

  final StackJob _self;
  final $Res Function(StackJob) _then;

/// Create a copy of StackJob
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? answers = null,Object? addresses = null,Object? needsLogin = null,Object? versionExists = null,Object? canRetry = null,}) {
  return _then(_self.copyWith(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as StackPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self.commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self.lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,answers: null == answers ? _self.answers : answers // ignore: cast_nullable_to_non_nullable
as Map<String, int>,addresses: null == addresses ? _self.addresses : addresses // ignore: cast_nullable_to_non_nullable
as List<ServiceAddress>,needsLogin: null == needsLogin ? _self.needsLogin : needsLogin // ignore: cast_nullable_to_non_nullable
as bool,versionExists: null == versionExists ? _self.versionExists : versionExists // ignore: cast_nullable_to_non_nullable
as bool,canRetry: null == canRetry ? _self.canRetry : canRetry // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [StackJob].
extension StackJobPatterns on StackJob {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StackJob value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StackJob() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StackJob value)  $default,){
final _that = this;
switch (_that) {
case _StackJob():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StackJob value)?  $default,){
final _that = this;
switch (_that) {
case _StackJob() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( StackPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  Map<String, int> answers,  List<ServiceAddress> addresses,  bool needsLogin,  bool versionExists,  bool canRetry)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StackJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.answers,_that.addresses,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( StackPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  Map<String, int> answers,  List<ServiceAddress> addresses,  bool needsLogin,  bool versionExists,  bool canRetry)  $default,) {final _that = this;
switch (_that) {
case _StackJob():
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.answers,_that.addresses,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( StackPlan plan,  int step,  List<JobCommand> commands,  List<String> lines,  JobOutcome outcome,  String? message,  Map<String, int> answers,  List<ServiceAddress> addresses,  bool needsLogin,  bool versionExists,  bool canRetry)?  $default,) {final _that = this;
switch (_that) {
case _StackJob() when $default != null:
return $default(_that.plan,_that.step,_that.commands,_that.lines,_that.outcome,_that.message,_that.answers,_that.addresses,_that.needsLogin,_that.versionExists,_that.canRetry);case _:
  return null;

}
}

}

/// @nodoc


class _StackJob implements StackJob {
  const _StackJob({required this.plan, this.step = -1, final  List<JobCommand> commands = const <JobCommand>[], final  List<String> lines = const <String>[], this.outcome = JobOutcome.running, this.message, final  Map<String, int> answers = const <String, int>{}, final  List<ServiceAddress> addresses = const <ServiceAddress>[], this.needsLogin = false, this.versionExists = false, this.canRetry = false}): _commands = commands,_lines = lines,_answers = answers,_addresses = addresses;
  

@override final  StackPlan plan;
/// Index of the step that runs, or that failed.
@override@JsonKey() final  int step;
 final  List<JobCommand> _commands;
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
/// The HTTP status that each service has answered with.
 final  Map<String, int> _answers;
/// The HTTP status that each service has answered with.
@override@JsonKey() Map<String, int> get answers {
  if (_answers is EqualUnmodifiableMapView) return _answers;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_answers);
}

 final  List<ServiceAddress> _addresses;
@override@JsonKey() List<ServiceAddress> get addresses {
  if (_addresses is EqualUnmodifiableListView) return _addresses;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_addresses);
}

/// Whether a login was refused.
@override@JsonKey() final  bool needsLogin;
/// Whether the registry already has one of the versions.
@override@JsonKey() final  bool versionExists;
@override@JsonKey() final  bool canRetry;

/// Create a copy of StackJob
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StackJobCopyWith<_StackJob> get copyWith => __$StackJobCopyWithImpl<_StackJob>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StackJob&&(identical(other.plan, plan) || other.plan == plan)&&(identical(other.step, step) || other.step == step)&&const DeepCollectionEquality().equals(other._commands, _commands)&&const DeepCollectionEquality().equals(other._lines, _lines)&&(identical(other.outcome, outcome) || other.outcome == outcome)&&(identical(other.message, message) || other.message == message)&&const DeepCollectionEquality().equals(other._answers, _answers)&&const DeepCollectionEquality().equals(other._addresses, _addresses)&&(identical(other.needsLogin, needsLogin) || other.needsLogin == needsLogin)&&(identical(other.versionExists, versionExists) || other.versionExists == versionExists)&&(identical(other.canRetry, canRetry) || other.canRetry == canRetry));
}


@override
int get hashCode => Object.hash(runtimeType,plan,step,const DeepCollectionEquality().hash(_commands),const DeepCollectionEquality().hash(_lines),outcome,message,const DeepCollectionEquality().hash(_answers),const DeepCollectionEquality().hash(_addresses),needsLogin,versionExists,canRetry);

@override
String toString() {
  return 'StackJob(plan: $plan, step: $step, commands: $commands, lines: $lines, outcome: $outcome, message: $message, answers: $answers, addresses: $addresses, needsLogin: $needsLogin, versionExists: $versionExists, canRetry: $canRetry)';
}


}

/// @nodoc
abstract mixin class _$StackJobCopyWith<$Res> implements $StackJobCopyWith<$Res> {
  factory _$StackJobCopyWith(_StackJob value, $Res Function(_StackJob) _then) = __$StackJobCopyWithImpl;
@override @useResult
$Res call({
 StackPlan plan, int step, List<JobCommand> commands, List<String> lines, JobOutcome outcome, String? message, Map<String, int> answers, List<ServiceAddress> addresses, bool needsLogin, bool versionExists, bool canRetry
});




}
/// @nodoc
class __$StackJobCopyWithImpl<$Res>
    implements _$StackJobCopyWith<$Res> {
  __$StackJobCopyWithImpl(this._self, this._then);

  final _StackJob _self;
  final $Res Function(_StackJob) _then;

/// Create a copy of StackJob
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? plan = null,Object? step = null,Object? commands = null,Object? lines = null,Object? outcome = null,Object? message = freezed,Object? answers = null,Object? addresses = null,Object? needsLogin = null,Object? versionExists = null,Object? canRetry = null,}) {
  return _then(_StackJob(
plan: null == plan ? _self.plan : plan // ignore: cast_nullable_to_non_nullable
as StackPlan,step: null == step ? _self.step : step // ignore: cast_nullable_to_non_nullable
as int,commands: null == commands ? _self._commands : commands // ignore: cast_nullable_to_non_nullable
as List<JobCommand>,lines: null == lines ? _self._lines : lines // ignore: cast_nullable_to_non_nullable
as List<String>,outcome: null == outcome ? _self.outcome : outcome // ignore: cast_nullable_to_non_nullable
as JobOutcome,message: freezed == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String?,answers: null == answers ? _self._answers : answers // ignore: cast_nullable_to_non_nullable
as Map<String, int>,addresses: null == addresses ? _self._addresses : addresses // ignore: cast_nullable_to_non_nullable
as List<ServiceAddress>,needsLogin: null == needsLogin ? _self.needsLogin : needsLogin // ignore: cast_nullable_to_non_nullable
as bool,versionExists: null == versionExists ? _self.versionExists : versionExists // ignore: cast_nullable_to_non_nullable
as bool,canRetry: null == canRetry ? _self.canRetry : canRetry // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

/// @nodoc
mixin _$StackState {

 ConnectionStatus get status; ConnectionNotice? get notice;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;/// Whether the user must choose a key file before connecting.
 bool get needsKey;/// The user and host connected to. Empty before the first connection.
 String get login;/// Whether the server has been looked at, and what it lacks.
 bool get isReady; StackIssue? get issue;/// Why the server could not be looked at.
 String? get problem;/// Those that this app has started on the server.
 List<StackGroup> get groups; CheckedStack? get code; StackJob? get job;/// Whether to ask about deploying the group that was just pushed.
 bool get asksToDeploy;/// What became of logins that the user typed.
 List<String> get loginNotes;
/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$StackStateCopyWith<StackState> get copyWith => _$StackStateCopyWithImpl<StackState>(this as StackState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is StackState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.isReady, isReady) || other.isReady == isReady)&&(identical(other.issue, issue) || other.issue == issue)&&(identical(other.problem, problem) || other.problem == problem)&&const DeepCollectionEquality().equals(other.groups, groups)&&(identical(other.code, code) || other.code == code)&&(identical(other.job, job) || other.job == job)&&(identical(other.asksToDeploy, asksToDeploy) || other.asksToDeploy == asksToDeploy)&&const DeepCollectionEquality().equals(other.loginNotes, loginNotes));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,isReady,issue,problem,const DeepCollectionEquality().hash(groups),code,job,asksToDeploy,const DeepCollectionEquality().hash(loginNotes));

@override
String toString() {
  return 'StackState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, isReady: $isReady, issue: $issue, problem: $problem, groups: $groups, code: $code, job: $job, asksToDeploy: $asksToDeploy, loginNotes: $loginNotes)';
}


}

/// @nodoc
abstract mixin class $StackStateCopyWith<$Res>  {
  factory $StackStateCopyWith(StackState value, $Res Function(StackState) _then) = _$StackStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, bool isReady, StackIssue? issue, String? problem, List<StackGroup> groups, CheckedStack? code, StackJob? job, bool asksToDeploy, List<String> loginNotes
});


$StackJobCopyWith<$Res>? get job;

}
/// @nodoc
class _$StackStateCopyWithImpl<$Res>
    implements $StackStateCopyWith<$Res> {
  _$StackStateCopyWithImpl(this._self, this._then);

  final StackState _self;
  final $Res Function(StackState) _then;

/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? isReady = null,Object? issue = freezed,Object? problem = freezed,Object? groups = null,Object? code = freezed,Object? job = freezed,Object? asksToDeploy = null,Object? loginNotes = null,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,isReady: null == isReady ? _self.isReady : isReady // ignore: cast_nullable_to_non_nullable
as bool,issue: freezed == issue ? _self.issue : issue // ignore: cast_nullable_to_non_nullable
as StackIssue?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,groups: null == groups ? _self.groups : groups // ignore: cast_nullable_to_non_nullable
as List<StackGroup>,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as CheckedStack?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as StackJob?,asksToDeploy: null == asksToDeploy ? _self.asksToDeploy : asksToDeploy // ignore: cast_nullable_to_non_nullable
as bool,loginNotes: null == loginNotes ? _self.loginNotes : loginNotes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}
/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StackJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $StackJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}


/// Adds pattern-matching-related methods to [StackState].
extension StackStatePatterns on StackState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _StackState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _StackState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _StackState value)  $default,){
final _that = this;
switch (_that) {
case _StackState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _StackState value)?  $default,){
final _that = this;
switch (_that) {
case _StackState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  StackIssue? issue,  String? problem,  List<StackGroup> groups,  CheckedStack? code,  StackJob? job,  bool asksToDeploy,  List<String> loginNotes)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _StackState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.groups,_that.code,_that.job,_that.asksToDeploy,_that.loginNotes);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  StackIssue? issue,  String? problem,  List<StackGroup> groups,  CheckedStack? code,  StackJob? job,  bool asksToDeploy,  List<String> loginNotes)  $default,) {final _that = this;
switch (_that) {
case _StackState():
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.groups,_that.code,_that.job,_that.asksToDeploy,_that.loginNotes);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  bool isReady,  StackIssue? issue,  String? problem,  List<StackGroup> groups,  CheckedStack? code,  StackJob? job,  bool asksToDeploy,  List<String> loginNotes)?  $default,) {final _that = this;
switch (_that) {
case _StackState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.isReady,_that.issue,_that.problem,_that.groups,_that.code,_that.job,_that.asksToDeploy,_that.loginNotes);case _:
  return null;

}
}

}

/// @nodoc


class _StackState extends StackState {
  const _StackState({this.status = ConnectionStatus.disconnected, this.notice, this.changedFingerprint, this.needsKey = false, this.login = '', this.isReady = false, this.issue, this.problem, final  List<StackGroup> groups = const <StackGroup>[], this.code, this.job, this.asksToDeploy = false, final  List<String> loginNotes = const <String>[]}): _groups = groups,_loginNotes = loginNotes,super._();
  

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
@override final  StackIssue? issue;
/// Why the server could not be looked at.
@override final  String? problem;
/// Those that this app has started on the server.
 final  List<StackGroup> _groups;
/// Those that this app has started on the server.
@override@JsonKey() List<StackGroup> get groups {
  if (_groups is EqualUnmodifiableListView) return _groups;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_groups);
}

@override final  CheckedStack? code;
@override final  StackJob? job;
/// Whether to ask about deploying the group that was just pushed.
@override@JsonKey() final  bool asksToDeploy;
/// What became of logins that the user typed.
 final  List<String> _loginNotes;
/// What became of logins that the user typed.
@override@JsonKey() List<String> get loginNotes {
  if (_loginNotes is EqualUnmodifiableListView) return _loginNotes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_loginNotes);
}


/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$StackStateCopyWith<_StackState> get copyWith => __$StackStateCopyWithImpl<_StackState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _StackState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.isReady, isReady) || other.isReady == isReady)&&(identical(other.issue, issue) || other.issue == issue)&&(identical(other.problem, problem) || other.problem == problem)&&const DeepCollectionEquality().equals(other._groups, _groups)&&(identical(other.code, code) || other.code == code)&&(identical(other.job, job) || other.job == job)&&(identical(other.asksToDeploy, asksToDeploy) || other.asksToDeploy == asksToDeploy)&&const DeepCollectionEquality().equals(other._loginNotes, _loginNotes));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,isReady,issue,problem,const DeepCollectionEquality().hash(_groups),code,job,asksToDeploy,const DeepCollectionEquality().hash(_loginNotes));

@override
String toString() {
  return 'StackState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, isReady: $isReady, issue: $issue, problem: $problem, groups: $groups, code: $code, job: $job, asksToDeploy: $asksToDeploy, loginNotes: $loginNotes)';
}


}

/// @nodoc
abstract mixin class _$StackStateCopyWith<$Res> implements $StackStateCopyWith<$Res> {
  factory _$StackStateCopyWith(_StackState value, $Res Function(_StackState) _then) = __$StackStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, bool isReady, StackIssue? issue, String? problem, List<StackGroup> groups, CheckedStack? code, StackJob? job, bool asksToDeploy, List<String> loginNotes
});


@override $StackJobCopyWith<$Res>? get job;

}
/// @nodoc
class __$StackStateCopyWithImpl<$Res>
    implements _$StackStateCopyWith<$Res> {
  __$StackStateCopyWithImpl(this._self, this._then);

  final _StackState _self;
  final $Res Function(_StackState) _then;

/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? isReady = null,Object? issue = freezed,Object? problem = freezed,Object? groups = null,Object? code = freezed,Object? job = freezed,Object? asksToDeploy = null,Object? loginNotes = null,}) {
  return _then(_StackState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,isReady: null == isReady ? _self.isReady : isReady // ignore: cast_nullable_to_non_nullable
as bool,issue: freezed == issue ? _self.issue : issue // ignore: cast_nullable_to_non_nullable
as StackIssue?,problem: freezed == problem ? _self.problem : problem // ignore: cast_nullable_to_non_nullable
as String?,groups: null == groups ? _self._groups : groups // ignore: cast_nullable_to_non_nullable
as List<StackGroup>,code: freezed == code ? _self.code : code // ignore: cast_nullable_to_non_nullable
as CheckedStack?,job: freezed == job ? _self.job : job // ignore: cast_nullable_to_non_nullable
as StackJob?,asksToDeploy: null == asksToDeploy ? _self.asksToDeploy : asksToDeploy // ignore: cast_nullable_to_non_nullable
as bool,loginNotes: null == loginNotes ? _self._loginNotes : loginNotes // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}

/// Create a copy of StackState
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$StackJobCopyWith<$Res>? get job {
    if (_self.job == null) {
    return null;
  }

  return $StackJobCopyWith<$Res>(_self.job!, (value) {
    return _then(_self.copyWith(job: value));
  });
}
}

// dart format on
