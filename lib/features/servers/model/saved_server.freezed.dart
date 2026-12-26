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
@JsonKey(includeToJson: false) int? get id; String get name; String get host; int get port; String get username; String? get group; String? get description; List<String> get tags;
/// Create a copy of SavedServer
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedServerCopyWith<SavedServer> get copyWith => _$SavedServerCopyWithImpl<SavedServer>(this as SavedServer, _$identity);

  /// Serializes this SavedServer to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedServer&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.host, host) || other.host == host)&&(identical(other.port, port) || other.port == port)&&(identical(other.username, username) || other.username == username)&&(identical(other.group, group) || other.group == group)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other.tags, tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,host,port,username,group,description,const DeepCollectionEquality().hash(tags));

@override
String toString() {
  return 'SavedServer(id: $id, name: $name, host: $host, port: $port, username: $username, group: $group, description: $description, tags: $tags)';
}


}

/// @nodoc
abstract mixin class $SavedServerCopyWith<$Res>  {
  factory $SavedServerCopyWith(SavedServer value, $Res Function(SavedServer) _then) = _$SavedServerCopyWithImpl;
@useResult
$Res call({
@JsonKey(includeToJson: false) int? id, String name, String host, int port, String username, String? group, String? description, List<String> tags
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
@pragma('vm:prefer-inline') @override $Res call({Object? id = freezed,Object? name = null,Object? host = null,Object? port = null,Object? username = null,Object? group = freezed,Object? description = freezed,Object? tags = null,}) {
  return _then(_self.copyWith(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self.tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags)  $default,) {final _that = this;
switch (_that) {
case _SavedServer():
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(includeToJson: false)  int? id,  String name,  String host,  int port,  String username,  String? group,  String? description,  List<String> tags)?  $default,) {final _that = this;
switch (_that) {
case _SavedServer() when $default != null:
return $default(_that.id,_that.name,_that.host,_that.port,_that.username,_that.group,_that.description,_that.tags);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SavedServer implements SavedServer {
  const _SavedServer({@JsonKey(includeToJson: false) this.id, required this.name, required this.host, this.port = 22, required this.username, this.group, this.description, final  List<String> tags = const <String>[]}): _tags = tags;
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
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedServer&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.host, host) || other.host == host)&&(identical(other.port, port) || other.port == port)&&(identical(other.username, username) || other.username == username)&&(identical(other.group, group) || other.group == group)&&(identical(other.description, description) || other.description == description)&&const DeepCollectionEquality().equals(other._tags, _tags));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,name,host,port,username,group,description,const DeepCollectionEquality().hash(_tags));

@override
String toString() {
  return 'SavedServer(id: $id, name: $name, host: $host, port: $port, username: $username, group: $group, description: $description, tags: $tags)';
}


}

/// @nodoc
abstract mixin class _$SavedServerCopyWith<$Res> implements $SavedServerCopyWith<$Res> {
  factory _$SavedServerCopyWith(_SavedServer value, $Res Function(_SavedServer) _then) = __$SavedServerCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(includeToJson: false) int? id, String name, String host, int port, String username, String? group, String? description, List<String> tags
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
@override @pragma('vm:prefer-inline') $Res call({Object? id = freezed,Object? name = null,Object? host = null,Object? port = null,Object? username = null,Object? group = freezed,Object? description = freezed,Object? tags = null,}) {
  return _then(_SavedServer(
id: freezed == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int?,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,host: null == host ? _self.host : host // ignore: cast_nullable_to_non_nullable
as String,port: null == port ? _self.port : port // ignore: cast_nullable_to_non_nullable
as int,username: null == username ? _self.username : username // ignore: cast_nullable_to_non_nullable
as String,group: freezed == group ? _self.group : group // ignore: cast_nullable_to_non_nullable
as String?,description: freezed == description ? _self.description : description // ignore: cast_nullable_to_non_nullable
as String?,tags: null == tags ? _self._tags : tags // ignore: cast_nullable_to_non_nullable
as List<String>,
  ));
}


}

// dart format on
