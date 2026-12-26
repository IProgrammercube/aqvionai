import 'package:freezed_annotation/freezed_annotation.dart';

part 'saved_server.freezed.dart';
part 'saved_server.g.dart';

/// Connection details of a server saved in the backend.
/// Never holds SSH passwords or private keys.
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
  }) = _SavedServer;

  factory SavedServer.fromJson(Map<String, dynamic> json) =>
      _$SavedServerFromJson(json);
}
