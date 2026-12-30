import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_server.freezed.dart';
part 'saved_server.g.dart';

/// Whether the signed-in user may connect to a server.
enum ServerAccess {
  /// The user has not asked for it.
  @JsonValue('NONE')
  none,
  @JsonValue('PENDING')
  pending,
  @JsonValue('APPROVED')
  approved,
  @JsonValue('DECLINED')
  declined,
}

/// A server saved in the backend. Never holds the private key, only its name.
@freezed
abstract class SavedServer with _$SavedServer {
  const factory SavedServer({
    /// Null until the backend has saved the server.
    @JsonKey(includeToJson: false) int? id,
    required String name,
    required String host,
    @Default(22) int port,
    required String username,
    String? group,
    String? description,
    @Default(<String>[]) List<String> tags,
    String? cloudProvider,
    String? cloudRegion,
    String? cloudInstanceId,

    /// Name of the key stored in the backend. Null when there is none.
    @JsonKey(includeToJson: false) String? sshKeyName,

    /// Always approved for admins and for the user's own servers. The backend
    /// gives out the key only then.
    @JsonKey(includeToJson: false)
    @Default(ServerAccess.approved)
    ServerAccess access,
  }) = _SavedServer;

  const SavedServer._();

  bool get canConnect => access == ServerAccess.approved;

  factory SavedServer.fromJson(Map<String, dynamic> json) =>
      _$SavedServerFromJson(json);
}
