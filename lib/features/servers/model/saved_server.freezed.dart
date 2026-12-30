// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'saved_server.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedServer {

/// Null until the backend has saved the server.
@JsonKey(includeToJson: false) int? get id; String get name; String get host; int get port; String get username; String? get group; String? get description; List<String> get tags; String? get cloudProvider; String? get cloudRegion; String? get cloudInstanceId;/// Name of the key stored in the backend. Null when there is none.
@JsonKey(includeToJson: false) String? get sshKeyName;/// Always approved for admins and for the user's own servers. The backend
/// gives out the key only then.
@JsonKey(includeToJson: false) ServerAccess get access;
/// Create a copy of SavedServer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedServerCopyWith<SavedServer> get copyWith => _$SavedServerCopyWithImpl<SavedServer>(this as SavedServer, _$identity);

  /// Serializes this SavedServer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedServer&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.host, host) || other.host == host)&&(identical(other.port, port) || other.port == port)&&(identical(other.username, username) || other.username == username)&&(identical(other.group, group) || other.group == group)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.tags, tags)&&(identical(other.cloudProvider, cloudProvider) || other.cloudProvider == cloudProvider)&&(identical(other.cloudRegion, cloudRegion) || other.cloudRegion == cloudRegion)&&(identical(other.cloudInstanceId, cloudInstanceId) || other.cloudInstanceId == cloudInstanceId)&&(identical(other.sshKeyName, sshKeyName) || other.sshKeyName == sshKeyName)&&(identical(other.access, access) || other.access == access));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,host,port,username,group,description,const DeepCollectionEquality().hash(tags),cloudProvider,cloudRegion,cloudInstanceId,sshKeyName,access);

@override
String toString() {
  return 'SavedServer(id: $id, name: $name, host: $host, port: $port, username: $username, group: $group, description: $description, tags: $tags, cloudProvider: $cloudProvider, cloudRegion: $cloudRegion, cloudInstanceId: $cloudInstanceId, sshKeyName: $sshKeyName, access: $access)';
}


}

/// @nodoc
abstract mixin class $SavedServerCopyWith<$Res>  {
  factory $SavedServerCopyWith(SavedServer value, $Res Function(SavedServer) _then) = _$SavedServerCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) int? id, String name, String host, int port, String username, String? group, String? description, List<String> tags, String? cloudProvider, String? cloudRegion, String? cloudInstanceId,@JsonKey(includeToJson: false) String? sshKeyName,@JsonKey(includeToJson: false) ServerAccess access
});




}
/// @nodoc
class _$SavedServerCopyWithImpl<$Res>
    implements $SavedServerCopyWith<$Res> {
  _$SavedServerCopyWithImpl(this._self, this._then);

  final SavedServer _self;
  final $Res Function(SavedServer) _then;

/// Create a copy of SavedServer
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? host = null,Object? port = null,Object? username = null,Object? group = freezed,Object? description = freezed,Object? tags = null,Object? cloudProvider = freezed,Object? cloudRegion = freezed,Object? cloudInstanceId = freezed,Object? sshKeyName = freezed,Object? access = null,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,cloudProvider: freezed == cloudProvider ? _self.cloudProvider : cloudProvider // ignore: cast_nullable_to_non_nullable
as String?,cloudRegion: freezed == cloudRegion ? _self.cloudRegion : cloudRegion // ignore: cast_nullable_to_non_nullable
as String?,cloudInstanceId: freezed == cloudInstanceId ? _self.cloudInstanceId : cloudInstanceId // ignore: cast_nullable_to_non_nullable
as String?,sshKeyName: freezed == sshKeyName ? _self.sshKeyName : sshKeyName // ignore: cast_nullable_to_non_nullable
as String?,access: null == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ServerAccess,
  ));
}

}


/// Adds pattern-matching-related methods to [SavedServer].
extension SavedServerPatterns on SavedServer {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavedServer value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavedServer value)  $default,){
final _that = this;
switch (_that) {
case _SavedServer():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavedServer value)?  $default,){
final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags,  String? cloudProvider,  String? cloudRegion,  String? cloudInstanceId, @JsonKey(includeToJson: false)  String? sshKeyName, @JsonKey(includeToJson: false)  ServerAccess access)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags,_that.cloudProvider,_that.cloudRegion,_that.cloudInstanceId,_that.sshKeyName,_that.access);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags,  String? cloudProvider,  String? cloudRegion,  String? cloudInstanceId, @JsonKey(includeToJson: false)  String? sshKeyName, @JsonKey(includeToJson: false)  ServerAccess access)  $default,) {final _that = this;
switch (_that) {
case _SavedServer():
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags,_that.cloudProvider,_that.cloudRegion,_that.cloudInstanceId,_that.sshKeyName,_that.access);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags,  String? cloudProvider,  String? cloudRegion,  String? cloudInstanceId, @JsonKey(includeToJson: false)  String? sshKeyName, @JsonKey(includeToJson: false)  ServerAccess access)?  $default,) {final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags,_that.cloudProvider,_that.cloudRegion,_that.cloudInstanceId,_that.sshKeyName,_that.access);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SavedServer extends SavedServer {
  const _SavedServer({@JsonKey(includeToJson: false) this.id, required this.name, required this.host, this.port = 22, required this.username, this.group, this.description, final  List<String> tags = const <String>[], this.cloudProvider, this.cloudRegion, this.cloudInstanceId, @JsonKey(includeToJson: false) this.sshKeyName, @JsonKey(includeToJson: false) this.access = ServerAccess.approved}): _tags = tags,super._();
  factory _SavedServer.fromJson(Map<String, dynamic> json) => _$SavedServerFromJson(json);

/// Null until the backend has saved the server.
@override@JsonKey(includeToJson: false) final  int? id;
@override final  String name;
@override final  String host;
@override@JsonKey() final  int port;
@override final  String username;
@override final  String? group;
@override final  String? description;
 final  List<String> _tags;
@override@JsonKey() List<String> get tags {
  if (_tags is EqualUnmodifiableListView) return _tags;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_tags);
}

@override final  String? cloudProvider;
@override final  String? cloudRegion;
@override final  String? cloudInstanceId;
/// Name of the key stored in the backend. Null when there is none.
@override@JsonKey(includeToJson: false) final  String? sshKeyName;
/// Always approved for admins and for the user's own servers. The backend
/// gives out the key only then.
@override@JsonKey(includeToJson: false) final  ServerAccess access;

/// Create a copy of SavedServer
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedServerCopyWith<_SavedServer> get copyWith => __$SavedServerCopyWithImpl<_SavedServer>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SavedServerToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedServer&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.host, host) || other.host == host)&&(identical(other.port, port) || other.port == port)&&(identical(other.username, username) || other.username == username)&&(identical(other.group, group) || other.group == group)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other._tags, _tags)&&(identical(other.cloudProvider, cloudProvider) || other.cloudProvider == cloudProvider)&&(identical(other.cloudRegion, cloudRegion) || other.cloudRegion == cloudRegion)&&(identical(other.cloudInstanceId, cloudInstanceId) || other.cloudInstanceId == cloudInstanceId)&&(identical(other.sshKeyName, sshKeyName) || other.sshKeyName == sshKeyName)&&(identical(other.access, access) || other.access == access));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,host,port,username,group,description,const DeepCollectionEquality().hash(_tags),cloudProvider,cloudRegion,cloudInstanceId,sshKeyName,access);

@override
String toString() {
  return 'SavedServer(id: $id, name: $name, host: $host, port: $port, username: $username, group: $group, description: $description, tags: $tags, cloudProvider: $cloudProvider, cloudRegion: $cloudRegion, cloudInstanceId: $cloudInstanceId, sshKeyName: $sshKeyName, access: $access)';
}


}

/// @nodoc
abstract mixin class _$SavedServerCopyWith<$Res> implements $SavedServerCopyWith<$Res> {
  factory _$SavedServerCopyWith(_SavedServer value, $Res Function(_SavedServer) _then) = __$SavedServerCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) int? id, String name, String host, int port, String username, String? group, String? description, List<String> tags, String? cloudProvider, String? cloudRegion, String? cloudInstanceId,@JsonKey(includeToJson: false) String? sshKeyName,@JsonKey(includeToJson: false) ServerAccess access
});




}
/// @nodoc
class __$SavedServerCopyWithImpl<$Res>
    implements _$SavedServerCopyWith<$Res> {
  __$SavedServerCopyWithImpl(this._self, this._then);

  final _SavedServer _self;
  final $Res Function(_SavedServer) _then;

/// Create a copy of SavedServer
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? host = null,Object? port = null,Object? username = null,Object? group = freezed,Object? description = freezed,Object? tags = null,Object? cloudProvider = freezed,Object? cloudRegion = freezed,Object? cloudInstanceId = freezed,Object? sshKeyName = freezed,Object? access = null,}) {
  return _then(_SavedServer(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,cloudProvider: freezed == cloudProvider ? _self.cloudProvider : cloudProvider // ignore: cast_nullable_to_non_nullable
as String?,cloudRegion: freezed == cloudRegion ? _self.cloudRegion : cloudRegion // ignore: cast_nullable_to_non_nullable
as String?,cloudInstanceId: freezed == cloudInstanceId ? _self.cloudInstanceId : cloudInstanceId // ignore: cast_nullable_to_non_nullable
as String?,sshKeyName: freezed == sshKeyName ? _self.sshKeyName : sshKeyName // ignore: cast_nullable_to_non_nullable
as String?,access: null == access ? _self.access : access // ignore: cast_nullable_to_non_nullable
as ServerAccess,
  ));
}


}

// dart format on
