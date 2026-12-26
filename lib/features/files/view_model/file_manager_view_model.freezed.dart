// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'file_manager_view_model.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FileManagerState {

 ConnectionStatus get status; ConnectionNotice? get notice;/// New identity of a server that has changed, until the user decides.
 String? get changedFingerprint;/// Whether the user must choose a key file before connecting.
 bool get needsKey;/// The user and host connected to. Empty before the first connection.
 String get login; String get folder; List<RemoteEntry> get entries; bool get isLoading;/// Names of the folders inside each folder seen so far.
 Map<String, List<String>> get tree;/// Sizes of the folders in [entries], as far as known.
 Map<String, FolderSize> get sizes; DiskSpace? get disk;/// Null while loading or when [cronProblem] is set.
 List<CronJob>? get cronJobs; String? get cronProblem; Transfer? get transfer;
/// Create a copy of FileManagerState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FileManagerStateCopyWith<FileManagerState> get copyWith => _$FileManagerStateCopyWithImpl<FileManagerState>(this as FileManagerState, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FileManagerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.folder, folder) || other.folder == folder)&&const DeepCollectionEquality().equals(other.entries, entries)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other.tree, tree)&&const DeepCollectionEquality().equals(other.sizes, sizes)&&(identical(other.disk, disk) || other.disk == disk)&&const DeepCollectionEquality().equals(other.cronJobs, cronJobs)&&(identical(other.cronProblem, cronProblem) || other.cronProblem == cronProblem)&&(identical(other.transfer, transfer) || other.transfer == transfer));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,folder,const DeepCollectionEquality().hash(entries),isLoading,const DeepCollectionEquality().hash(tree),const DeepCollectionEquality().hash(sizes),disk,const DeepCollectionEquality().hash(cronJobs),cronProblem,transfer);

@override
String toString() {
  return 'FileManagerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, folder: $folder, entries: $entries, isLoading: $isLoading, tree: $tree, sizes: $sizes, disk: $disk, cronJobs: $cronJobs, cronProblem: $cronProblem, transfer: $transfer)';
}


}

/// @nodoc
abstract mixin class $FileManagerStateCopyWith<$Res>  {
  factory $FileManagerStateCopyWith(FileManagerState value, $Res Function(FileManagerState) _then) = _$FileManagerStateCopyWithImpl;
@useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, String folder, List<RemoteEntry> entries, bool isLoading, Map<String, List<String>> tree, Map<String, FolderSize> sizes, DiskSpace? disk, List<CronJob>? cronJobs, String? cronProblem, Transfer? transfer
});




}
/// @nodoc
class _$FileManagerStateCopyWithImpl<$Res>
    implements $FileManagerStateCopyWith<$Res> {
  _$FileManagerStateCopyWithImpl(this._self, this._then);

  final FileManagerState _self;
  final $Res Function(FileManagerState) _then;

/// Create a copy of FileManagerState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? folder = null,Object? entries = null,Object? isLoading = null,Object? tree = null,Object? sizes = null,Object? disk = freezed,Object? cronJobs = freezed,Object? cronProblem = freezed,Object? transfer = freezed,}) {
  return _then(_self.copyWith(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,folder: null == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as String,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<RemoteEntry>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,tree: null == tree ? _self.tree : tree // ignore: cast_nullable_to_non_nullable
as Map<String, List<String>>,sizes: null == sizes ? _self.sizes : sizes // ignore: cast_nullable_to_non_nullable
as Map<String, FolderSize>,disk: freezed == disk ? _self.disk : disk // ignore: cast_nullable_to_non_nullable
as DiskSpace?,cronJobs: freezed == cronJobs ? _self.cronJobs : cronJobs // ignore: cast_nullable_to_non_nullable
as List<CronJob>?,cronProblem: freezed == cronProblem ? _self.cronProblem : cronProblem // ignore: cast_nullable_to_non_nullable
as String?,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as Transfer?,
  ));
}

}


/// Adds pattern-matching-related methods to [FileManagerState].
extension FileManagerStatePatterns on FileManagerState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FileManagerState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FileManagerState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FileManagerState value)  $default,){
final _that = this;
switch (_that) {
case _FileManagerState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FileManagerState value)?  $default,){
final _that = this;
switch (_that) {
case _FileManagerState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  String folder,  List<RemoteEntry> entries,  bool isLoading,  Map<String, List<String>> tree,  Map<String, FolderSize> sizes,  DiskSpace? disk,  List<CronJob>? cronJobs,  String? cronProblem,  Transfer? transfer)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FileManagerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.folder,_that.entries,_that.isLoading,_that.tree,_that.sizes,_that.disk,_that.cronJobs,_that.cronProblem,_that.transfer);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  String folder,  List<RemoteEntry> entries,  bool isLoading,  Map<String, List<String>> tree,  Map<String, FolderSize> sizes,  DiskSpace? disk,  List<CronJob>? cronJobs,  String? cronProblem,  Transfer? transfer)  $default,) {final _that = this;
switch (_that) {
case _FileManagerState():
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.folder,_that.entries,_that.isLoading,_that.tree,_that.sizes,_that.disk,_that.cronJobs,_that.cronProblem,_that.transfer);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( ConnectionStatus status,  ConnectionNotice? notice,  String? changedFingerprint,  bool needsKey,  String login,  String folder,  List<RemoteEntry> entries,  bool isLoading,  Map<String, List<String>> tree,  Map<String, FolderSize> sizes,  DiskSpace? disk,  List<CronJob>? cronJobs,  String? cronProblem,  Transfer? transfer)?  $default,) {final _that = this;
switch (_that) {
case _FileManagerState() when $default != null:
return $default(_that.status,_that.notice,_that.changedFingerprint,_that.needsKey,_that.login,_that.folder,_that.entries,_that.isLoading,_that.tree,_that.sizes,_that.disk,_that.cronJobs,_that.cronProblem,_that.transfer);case _:
  return null;

}
}

}

/// @nodoc


class _FileManagerState implements FileManagerState {
  const _FileManagerState({this.status = ConnectionStatus.disconnected, this.notice, this.changedFingerprint, this.needsKey = false, this.login = '', this.folder = '/', final  List<RemoteEntry> entries = const <RemoteEntry>[], this.isLoading = false, final  Map<String, List<String>> tree = const <String, List<String>>{}, final  Map<String, FolderSize> sizes = const <String, FolderSize>{}, this.disk, final  List<CronJob>? cronJobs, this.cronProblem, this.transfer}): _entries = entries,_tree = tree,_sizes = sizes,_cronJobs = cronJobs;
  

@override@JsonKey() final  ConnectionStatus status;
@override final  ConnectionNotice? notice;
/// New identity of a server that has changed, until the user decides.
@override final  String? changedFingerprint;
/// Whether the user must choose a key file before connecting.
@override@JsonKey() final  bool needsKey;
/// The user and host connected to. Empty before the first connection.
@override@JsonKey() final  String login;
@override@JsonKey() final  String folder;
 final  List<RemoteEntry> _entries;
@override@JsonKey() List<RemoteEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

@override@JsonKey() final  bool isLoading;
/// Names of the folders inside each folder seen so far.
 final  Map<String, List<String>> _tree;
/// Names of the folders inside each folder seen so far.
@override@JsonKey() Map<String, List<String>> get tree {
  if (_tree is EqualUnmodifiableMapView) return _tree;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_tree);
}

/// Sizes of the folders in [entries], as far as known.
 final  Map<String, FolderSize> _sizes;
/// Sizes of the folders in [entries], as far as known.
@override@JsonKey() Map<String, FolderSize> get sizes {
  if (_sizes is EqualUnmodifiableMapView) return _sizes;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_sizes);
}

@override final  DiskSpace? disk;
/// Null while loading or when [cronProblem] is set.
 final  List<CronJob>? _cronJobs;
/// Null while loading or when [cronProblem] is set.
@override List<CronJob>? get cronJobs {
  final value = _cronJobs;
  if (value == null) return null;
  if (_cronJobs is EqualUnmodifiableListView) return _cronJobs;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(value);
}

@override final  String? cronProblem;
@override final  Transfer? transfer;

/// Create a copy of FileManagerState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FileManagerStateCopyWith<_FileManagerState> get copyWith => __$FileManagerStateCopyWithImpl<_FileManagerState>(this, _$identity);



@override
bool operator ==(Object other) {
  return identical(this, other) || (other.runtimeType == runtimeType&&other is _FileManagerState&&(identical(other.status, status) || other.status == status)&&(identical(other.notice, notice) || other.notice == notice)&&(identical(other.changedFingerprint, changedFingerprint) || other.changedFingerprint == changedFingerprint)&&(identical(other.needsKey, needsKey) || other.needsKey == needsKey)&&(identical(other.login, login) || other.login == login)&&(identical(other.folder, folder) || other.folder == folder)&&const DeepCollectionEquality().equals(other._entries, _entries)&&(identical(other.isLoading, isLoading) || other.isLoading == isLoading)&&const DeepCollectionEquality().equals(other._tree, _tree)&&const DeepCollectionEquality().equals(other._sizes, _sizes)&&(identical(other.disk, disk) || other.disk == disk)&&const DeepCollectionEquality().equals(other._cronJobs, _cronJobs)&&(identical(other.cronProblem, cronProblem) || other.cronProblem == cronProblem)&&(identical(other.transfer, transfer) || other.transfer == transfer));
}


@override
int get hashCode => Object.hash(runtimeType,status,notice,changedFingerprint,needsKey,login,folder,const DeepCollectionEquality().hash(_entries),isLoading,const DeepCollectionEquality().hash(_tree),const DeepCollectionEquality().hash(_sizes),disk,const DeepCollectionEquality().hash(_cronJobs),cronProblem,transfer);

@override
String toString() {
  return 'FileManagerState(status: $status, notice: $notice, changedFingerprint: $changedFingerprint, needsKey: $needsKey, login: $login, folder: $folder, entries: $entries, isLoading: $isLoading, tree: $tree, sizes: $sizes, disk: $disk, cronJobs: $cronJobs, cronProblem: $cronProblem, transfer: $transfer)';
}


}

/// @nodoc
abstract mixin class _$FileManagerStateCopyWith<$Res> implements $FileManagerStateCopyWith<$Res> {
  factory _$FileManagerStateCopyWith(_FileManagerState value, $Res Function(_FileManagerState) _then) = __$FileManagerStateCopyWithImpl;
@override @useResult
$Res call({
 ConnectionStatus status, ConnectionNotice? notice, String? changedFingerprint, bool needsKey, String login, String folder, List<RemoteEntry> entries, bool isLoading, Map<String, List<String>> tree, Map<String, FolderSize> sizes, DiskSpace? disk, List<CronJob>? cronJobs, String? cronProblem, Transfer? transfer
});




}
/// @nodoc
class __$FileManagerStateCopyWithImpl<$Res>
    implements _$FileManagerStateCopyWith<$Res> {
  __$FileManagerStateCopyWithImpl(this._self, this._then);

  final _FileManagerState _self;
  final $Res Function(_FileManagerState) _then;

/// Create a copy of FileManagerState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? status = null,Object? notice = freezed,Object? changedFingerprint = freezed,Object? needsKey = null,Object? login = null,Object? folder = null,Object? entries = null,Object? isLoading = null,Object? tree = null,Object? sizes = null,Object? disk = freezed,Object? cronJobs = freezed,Object? cronProblem = freezed,Object? transfer = freezed,}) {
  return _then(_FileManagerState(
status: null == status ? _self.status : status // ignore: cast_nullable_to_non_nullable
as ConnectionStatus,notice: freezed == notice ? _self.notice : notice // ignore: cast_nullable_to_non_nullable
as ConnectionNotice?,changedFingerprint: freezed == changedFingerprint ? _self.changedFingerprint : changedFingerprint // ignore: cast_nullable_to_non_nullable
as String?,needsKey: null == needsKey ? _self.needsKey : needsKey // ignore: cast_nullable_to_non_nullable
as bool,login: null == login ? _self.login : login // ignore: cast_nullable_to_non_nullable
as String,folder: null == folder ? _self.folder : folder // ignore: cast_nullable_to_non_nullable
as String,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<RemoteEntry>,isLoading: null == isLoading ? _self.isLoading : isLoading // ignore: cast_nullable_to_non_nullable
as bool,tree: null == tree ? _self._tree : tree // ignore: cast_nullable_to_non_nullable
as Map<String, List<String>>,sizes: null == sizes ? _self._sizes : sizes // ignore: cast_nullable_to_non_nullable
as Map<String, FolderSize>,disk: freezed == disk ? _self.disk : disk // ignore: cast_nullable_to_non_nullable
as DiskSpace?,cronJobs: freezed == cronJobs ? _self._cronJobs : cronJobs // ignore: cast_nullable_to_non_nullable
as List<CronJob>?,cronProblem: freezed == cronProblem ? _self.cronProblem : cronProblem // ignore: cast_nullable_to_non_nullable
as String?,transfer: freezed == transfer ? _self.transfer : transfer // ignore: cast_nullable_to_non_nullable
as Transfer?,
  ));
}


}

// dart format on
