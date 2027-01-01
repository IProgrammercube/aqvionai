// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'connection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$SavedConnection {

 int get id; ConnectionKind get kind;/// Tells apart the logins of one kind.
 String get name; Map<String, String> get details;/// Whether a password or token is stored.
 bool get hasSecret;
/// Create a copy of SavedConnection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$SavedConnectionCopyWith<SavedConnection> get copyWith => _$SavedConnectionCopyWithImpl<SavedConnection>(this as SavedConnection, _$identity);

  /// Serializes this SavedConnection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is SavedConnection&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other.details, details)&&(identical(other.hasSecret, hasSecret) || other.hasSecret == hasSecret));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,name,const DeepCollectionEquality().hash(details),hasSecret);

@override
String toString() {
  return 'SavedConnection(id: $id, kind: $kind, name: $name, details: $details, hasSecret: $hasSecret)';
}


}

/// @nodoc
abstract mixin class $SavedConnectionCopyWith<$Res>  {
  factory $SavedConnectionCopyWith(SavedConnection value, $Res Function(SavedConnection) _then) = _$SavedConnectionCopyWithImpl;
@useResult
$Res call({
 int id, ConnectionKind kind, String name, Map<String, String> details, bool hasSecret
});




}
/// @nodoc
class _$SavedConnectionCopyWithImpl<$Res>
    implements $SavedConnectionCopyWith<$Res> {
  _$SavedConnectionCopyWithImpl(this._self, this._then);

  final SavedConnection _self;
  final $Res Function(SavedConnection) _then;

/// Create a copy of SavedConnection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? kind = null,Object? name = null,Object? details = null,Object? hasSecret = null,}) {
  return _then(_self.copyWith(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ConnectionKind,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self.details : details // ignore: cast_nullable_to_non_nullable
as Map<String, String>,hasSecret: null == hasSecret ? _self.hasSecret : hasSecret // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}

}


/// Adds pattern-matching-related methods to [SavedConnection].
extension SavedConnectionPatterns on SavedConnection {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _SavedConnection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _SavedConnection() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _SavedConnection value)  $default,){
final _that = this;
switch (_that) {
case _SavedConnection():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _SavedConnection value)?  $default,){
final _that = this;
switch (_that) {
case _SavedConnection() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( int id,  ConnectionKind kind,  String name,  Map<String, String> details,  bool hasSecret)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _SavedConnection() when $default != null:
return $default(_that.id,_that.kind,_that.name,_that.details,_that.hasSecret);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( int id,  ConnectionKind kind,  String name,  Map<String, String> details,  bool hasSecret)  $default,) {final _that = this;
switch (_that) {
case _SavedConnection():
return $default(_that.id,_that.kind,_that.name,_that.details,_that.hasSecret);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( int id,  ConnectionKind kind,  String name,  Map<String, String> details,  bool hasSecret)?  $default,) {final _that = this;
switch (_that) {
case _SavedConnection() when $default != null:
return $default(_that.id,_that.kind,_that.name,_that.details,_that.hasSecret);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _SavedConnection extends SavedConnection {
  const _SavedConnection({required this.id, required this.kind, required this.name, required final  Map<String, String> details, required this.hasSecret}): _details = details,super._();
  factory _SavedConnection.fromJson(Map<String, dynamic> json) => _$SavedConnectionFromJson(json);

@override final  int id;
@override final  ConnectionKind kind;
/// Tells apart the logins of one kind.
@override final  String name;
 final  Map<String, String> _details;
@override Map<String, String> get details {
  if (_details is EqualUnmodifiableMapView) return _details;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_details);
}

/// Whether a password or token is stored.
@override final  bool hasSecret;

/// Create a copy of SavedConnection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$SavedConnectionCopyWith<_SavedConnection> get copyWith => __$SavedConnectionCopyWithImpl<_SavedConnection>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$SavedConnectionToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _SavedConnection&&(identical(other.id, id) || other.id == id)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.name, name) || other.name == name)&&const DeepCollectionEquality().equals(other._details, _details)&&(identical(other.hasSecret, hasSecret) || other.hasSecret == hasSecret));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,id,kind,name,const DeepCollectionEquality().hash(_details),hasSecret);

@override
String toString() {
  return 'SavedConnection(id: $id, kind: $kind, name: $name, details: $details, hasSecret: $hasSecret)';
}


}

/// @nodoc
abstract mixin class _$SavedConnectionCopyWith<$Res> implements $SavedConnectionCopyWith<$Res> {
  factory _$SavedConnectionCopyWith(_SavedConnection value, $Res Function(_SavedConnection) _then) = __$SavedConnectionCopyWithImpl;
@override @useResult
$Res call({
 int id, ConnectionKind kind, String name, Map<String, String> details, bool hasSecret
});




}
/// @nodoc
class __$SavedConnectionCopyWithImpl<$Res>
    implements _$SavedConnectionCopyWith<$Res> {
  __$SavedConnectionCopyWithImpl(this._self, this._then);

  final _SavedConnection _self;
  final $Res Function(_SavedConnection) _then;

/// Create a copy of SavedConnection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? kind = null,Object? name = null,Object? details = null,Object? hasSecret = null,}) {
  return _then(_SavedConnection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as int,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as ConnectionKind,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,details: null == details ? _self._details : details // ignore: cast_nullable_to_non_nullable
as Map<String, String>,hasSecret: null == hasSecret ? _self.hasSecret : hasSecret // ignore: cast_nullable_to_non_nullable
as bool,
  ));
}


}


/// @nodoc
mixin _$ConnectionTest {

 bool get ok; String get message;
/// Create a copy of ConnectionTest
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$ConnectionTestCopyWith<ConnectionTest> get copyWith => _$ConnectionTestCopyWithImpl<ConnectionTest>(this as ConnectionTest, _$identity);

  /// Serializes this ConnectionTest to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is ConnectionTest&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,message);

@override
String toString() {
  return 'ConnectionTest(ok: $ok, message: $message)';
}


}

/// @nodoc
abstract mixin class $ConnectionTestCopyWith<$Res>  {
  factory $ConnectionTestCopyWith(ConnectionTest value, $Res Function(ConnectionTest) _then) = _$ConnectionTestCopyWithImpl;
@useResult
$Res call({
 bool ok, String message
});




}
/// @nodoc
class _$ConnectionTestCopyWithImpl<$Res>
    implements $ConnectionTestCopyWith<$Res> {
  _$ConnectionTestCopyWithImpl(this._self, this._then);

  final ConnectionTest _self;
  final $Res Function(ConnectionTest) _then;

/// Create a copy of ConnectionTest
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? ok = null,Object? message = null,}) {
  return _then(_self.copyWith(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [ConnectionTest].
extension ConnectionTestPatterns on ConnectionTest {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _ConnectionTest value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _ConnectionTest() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _ConnectionTest value)  $default,){
final _that = this;
switch (_that) {
case _ConnectionTest():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _ConnectionTest value)?  $default,){
final _that = this;
switch (_that) {
case _ConnectionTest() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( bool ok,  String message)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _ConnectionTest() when $default != null:
return $default(_that.ok,_that.message);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( bool ok,  String message)  $default,) {final _that = this;
switch (_that) {
case _ConnectionTest():
return $default(_that.ok,_that.message);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( bool ok,  String message)?  $default,) {final _that = this;
switch (_that) {
case _ConnectionTest() when $default != null:
return $default(_that.ok,_that.message);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _ConnectionTest implements ConnectionTest {
  const _ConnectionTest({required this.ok, required this.message});
  factory _ConnectionTest.fromJson(Map<String, dynamic> json) => _$ConnectionTestFromJson(json);

@override final  bool ok;
@override final  String message;

/// Create a copy of ConnectionTest
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$ConnectionTestCopyWith<_ConnectionTest> get copyWith => __$ConnectionTestCopyWithImpl<_ConnectionTest>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$ConnectionTestToJson(this, );
}

@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _ConnectionTest&&(identical(other.ok, ok) || other.ok == ok)&&(identical(other.message, message) || other.message == message));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode => Object.hash(runtimeType,ok,message);

@override
String toString() {
  return 'ConnectionTest(ok: $ok, message: $message)';
}


}

/// @nodoc
abstract mixin class _$ConnectionTestCopyWith<$Res> implements $ConnectionTestCopyWith<$Res> {
  factory _$ConnectionTestCopyWith(_ConnectionTest value, $Res Function(_ConnectionTest) _then) = __$ConnectionTestCopyWithImpl;
@override @useResult
$Res call({
 bool ok, String message
});




}
/// @nodoc
class __$ConnectionTestCopyWithImpl<$Res>
    implements _$ConnectionTestCopyWith<$Res> {
  __$ConnectionTestCopyWithImpl(this._self, this._then);

  final _ConnectionTest _self;
  final $Res Function(_ConnectionTest) _then;

/// Create a copy of ConnectionTest
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? ok = null,Object? message = null,}) {
  return _then(_ConnectionTest(
ok: null == ok ? _self.ok : ok // ignore: cast_nullable_to_non_nullable
as bool,message: null == message ? _self.message : message // ignore: cast_nullable_to_non_nullable
as String,
  ));
}


}

// dart format on
