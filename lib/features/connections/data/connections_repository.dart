import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/connections/data/connections_api.dart';
import 'package:aqvionai/features/connections/model/connection.dart';

/// Saved logins. An empty secret keeps or uses the stored one.
class ConnectionsRepository {
  ConnectionsRepository(this._api);

  final ConnectionsApi _api;

  Future<List<SavedConnection>> list() => guardApiCall(_api.list);

  Future<SavedConnection> save(
          ConnectionKind kind, Map<String, String> details, String secret) =>
      guardApiCall(
          () => _api.save(_name(kind), details, _orNull(secret)));

  Future<void> delete(ConnectionKind kind) =>
      guardApiCall(() => _api.delete(_name(kind)));

  Future<ConnectionTest> test(
          ConnectionKind kind, Map<String, String> details, String secret) =>
      guardApiCall(
          () => _api.test(_name(kind), details, _orNull(secret)));

  static String _name(ConnectionKind kind) => kind.name.toUpperCase();

  static String? _orNull(String secret) =>
      secret.trim().isEmpty ? null : secret;
}

final connectionsRepositoryProvider = Provider<ConnectionsRepository>(
    (ref) => ConnectionsRepository(ref.watch(connectionsApiProvider)));
