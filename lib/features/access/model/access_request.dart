import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/features/servers/model/saved_server.dart';

part 'access_request.freezed.dart';
part 'access_request.g.dart';

/// A user's request to connect to a server, as the admin sees it.
@freezed
abstract class AccessRequest with _$AccessRequest {
  const factory AccessRequest({
    required int id,
    String? userName,
    required String userEmail,
    required String serverName,
    required String projectName,
    required String reason,
    required ServerAccess status,
    required DateTime requestedAt,
  }) = _AccessRequest;

  factory AccessRequest.fromJson(Map<String, dynamic> json) =>
      _$AccessRequestFromJson(json);
}
