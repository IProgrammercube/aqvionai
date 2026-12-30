// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'access_request.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$AccessRequest {

 int get id; String? get userName; String get userEmail; int get serverId; String get serverName; String get projectName; String get reason; ServerAccess get status; DateTime get requestedAt;/// Null while the request waits.
 DateTime? get decidedAt;/// False while the user has not seen the decision.
 bool get seen;
/// Create a copy of AccessRequest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$AccessRequestCopyWith<AccessRequest> get copyWith => _$AccessRequestCopyWithImpl<AccessRequest>(this as AccessRequest, _$identity);

  /// Serializes this AccessRequest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is AccessRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.userName, userName) || other.userName == userName)&&(identical(other.userEmail, userEmail) || other.userEmail == userEmail)&&(identical(other.serverId, serverId) || other.serverId == serverId)&&(identical(other.serverName, serverName) || other.serverName == serverName)&&(identical(other.projectName, projectName) || other.projectName == projectName)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.seen, seen) || other.seen == seen));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userName,userEmail,serverId,serverName,projectName,reason,status,requestedAt,decidedAt,seen);

@override
String toString() {
  return 'AccessRequest(id: $id, userName: $userName, userEmail: $userEmail, serverId: $serverId, serverName: $serverName, projectName: $projectName, reason: $reason, status: $status, requestedAt: $requestedAt, decidedAt: $decidedAt, seen: $seen)';
}


}

/// @nodoc
abstract mixin class $AccessRequestCopyWith<$Res>  {
  factory $AccessRequestCopyWith(AccessRequest value, $Res Function(AccessRequest) _then) = _$AccessRequestCopyWithImpl;
@useResult
$Res call({
 int id, String? userName, String userEmail, int serverId, String serverName, String projectName, String reason, ServerAccess status, DateTime requestedAt, DateTime? decidedAt, bool seen
});




}
/// @nodoc
class _$AccessRequestCopyWithImpl<$Res>
    implements $AccessRequestCopyWith<$Res> {
  _$AccessRequestCopyWithImpl(this._self, this._then);

  final AccessRequest _self;
  final $Res Function(AccessRequest) _then;

/// Create a copy of AccessRequest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? userName = freezed,Object? userEmail = null,Object? serverId = null,Object? serverName = null,Object? projectName = null,Object? reason = null,Object? status = null,Object? requestedAt = null,Object? decidedAt = freezed,Object? seen = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,userEmail: null == userEmail ? _self.userEmail : userEmail // ignore: cast_nullable_to_non_nullable
as String,serverId: null == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as int,serverName: null == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String,projectName: null == projectName ? _self.projectName : projectName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ServerAccess,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,seen: null == seen ? _self.seen : seen // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [AccessRequest].
extension AccessRequestPatterns on AccessRequest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _AccessRequest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _AccessRequest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _AccessRequest value)  $default,){
final _that = this;
switch (_that) {
case _AccessRequest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _AccessRequest value)?  $default,){
final _that = this;
switch (_that) {
case _AccessRequest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  String? userName,  String userEmail,  int serverId,  String serverName,  String projectName,  String reason,  ServerAccess status,  DateTime requestedAt,  DateTime? decidedAt,  bool seen)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _AccessRequest() when $default != null:
return $default(_that.id,_that.userName,_that.userEmail,_that.serverId,_that.serverName,_that.projectName,_that.reason,_that.status,_that.requestedAt,_that.decidedAt,_that.seen);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  String? userName,  String userEmail,  int serverId,  String serverName,  String projectName,  String reason,  ServerAccess status,  DateTime requestedAt,  DateTime? decidedAt,  bool seen)  $default,) {final _that = this;
switch (_that) {
case _AccessRequest():
return $default(_that.id,_that.userName,_that.userEmail,_that.serverId,_that.serverName,_that.projectName,_that.reason,_that.status,_that.requestedAt,_that.decidedAt,_that.seen);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  String? userName,  String userEmail,  int serverId,  String serverName,  String projectName,  String reason,  ServerAccess status,  DateTime requestedAt,  DateTime? decidedAt,  bool seen)?  $default,) {final _that = this;
switch (_that) {
case _AccessRequest() when $default != null:
return $default(_that.id,_that.userName,_that.userEmail,_that.serverId,_that.serverName,_that.projectName,_that.reason,_that.status,_that.requestedAt,_that.decidedAt,_that.seen);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _AccessRequest implements AccessRequest {
  const _AccessRequest({required this.id, this.userName, required this.userEmail, required this.serverId, required this.serverName, required this.projectName, required this.reason, required this.status, required this.requestedAt, this.decidedAt, this.seen = true});
  factory _AccessRequest.fromJson(Map<String, dynamic> json) => _$AccessRequestFromJson(json);

@override final  int id;
@override final  String? userName;
@override final  String userEmail;
@override final  int serverId;
@override final  String serverName;
@override final  String projectName;
@override final  String reason;
@override final  ServerAccess status;
@override final  DateTime requestedAt;
/// Null while the request waits.
@override final  DateTime? decidedAt;
/// False while the user has not seen the decision.
@override@JsonKey() final  bool seen;

/// Create a copy of AccessRequest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$AccessRequestCopyWith<_AccessRequest> get copyWith => __$AccessRequestCopyWithImpl<_AccessRequest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$AccessRequestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _AccessRequest&&(identical(other.id, id) || other.id == id)&&(identical(other.userName, userName) || other.userName == userName)&&(identical(other.userEmail, userEmail) || other.userEmail == userEmail)&&(identical(other.serverId, serverId) || other.serverId == serverId)&&(identical(other.serverName, serverName) || other.serverName == serverName)&&(identical(other.projectName, projectName) || other.projectName == projectName)&&(identical(other.reason, reason) || other.reason == reason)&&(identical(other.status, status) || other.status == status)&&(identical(other.requestedAt, requestedAt) || other.requestedAt == requestedAt)&&(identical(other.decidedAt, decidedAt) || other.decidedAt == decidedAt)&&(identical(other.seen, seen) || other.seen == seen));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,userName,userEmail,serverId,serverName,projectName,reason,status,requestedAt,decidedAt,seen);

@override
String toString() {
  return 'AccessRequest(id: $id, userName: $userName, userEmail: $userEmail, serverId: $serverId, serverName: $serverName, projectName: $projectName, reason: $reason, status: $status, requestedAt: $requestedAt, decidedAt: $decidedAt, seen: $seen)';
}


}

/// @nodoc
abstract mixin class _$AccessRequestCopyWith<$Res> implements $AccessRequestCopyWith<$Res> {
  factory _$AccessRequestCopyWith(_AccessRequest value, $Res Function(_AccessRequest) _then) = __$AccessRequestCopyWithImpl;
@override @useResult
$Res call({
 int id, String? userName, String userEmail, int serverId, String serverName, String projectName, String reason, ServerAccess status, DateTime requestedAt, DateTime? decidedAt, bool seen
});




}
/// @nodoc
class __$AccessRequestCopyWithImpl<$Res>
    implements _$AccessRequestCopyWith<$Res> {
  __$AccessRequestCopyWithImpl(this._self, this._then);

  final _AccessRequest _self;
  final $Res Function(_AccessRequest) _then;

/// Create a copy of AccessRequest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? userName = freezed,Object? userEmail = null,Object? serverId = null,Object? serverName = null,Object? projectName = null,Object? reason = null,Object? status = null,Object? requestedAt = null,Object? decidedAt = freezed,Object? seen = null,}) {
  return _then(_AccessRequest(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,userName: freezed == userName ? _self.userName : userName // ignore: cast_nullable_to_non_nullable
as String?,userEmail: null == userEmail ? _self.userEmail : userEmail // ignore: cast_nullable_to_non_nullable
as String,serverId: null == serverId ? _self.serverId : serverId // ignore: cast_nullable_to_non_nullable
as int,serverName: null == serverName ? _self.serverName : serverName // ignore: cast_nullable_to_non_nullable
as String,projectName: null == projectName ? _self.projectName : projectName // ignore: cast_nullable_to_non_nullable
as String,reason: null == reason ? _self.reason : reason // ignore: cast_nullable_to_non_nullable
as String,status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ServerAccess,requestedAt: null == requestedAt ? _self.requestedAt : requestedAt // ignore: cast_nullable_to_non_nullable
as DateTime,decidedAt: freezed == decidedAt ? _self.decidedAt : decidedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,seen: null == seen ? _self.seen : seen // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}

// dart format on
