import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/connections/data/connections_api.dart';
import 'package:aqvionai/features/connections/model/connection.dart';

/// Saved logins. An empty secret keeps or uses the stored one.
class ConnectionsRepository {
  ConnectionsRepository(this._api);

  final ConnectionsApi _api;

  Future<List<SavedConnection>> list() => guardApiCall(_api.list);

  /// Without an [id], a new one is added.
  Future<SavedConnection> save(ConnectionKind kind, int? id, String name,
          Map<String, String> details, String secret) =>
      guardApiCall(() => id == null
          ? _api.add(_name(kind), name, details, _orNull(secret))
          : _api.change(_name(kind), id, name, details, _orNull(secret)));

  /// The saved password or token, only for setting up Jenkins and for
  /// downloading images. Never show or store it.
  Future<String> secret(SavedConnection login) async => (await guardApiCall(
      () => _api.secret(_name(login.kind), login.id)))['secret']!;

  Future<void> delete(ConnectionKind kind, int id) =>
      guardApiCall(() => _api.delete(_name(kind), id));

  /// [id] is the login whose stored secret is used if [secret] is empty.
  Future<ConnectionTest> test(ConnectionKind kind, int? id,
          Map<String, String> details, String secret) =>
      guardApiCall(
          () => _api.test(_name(kind), id, details, _orNull(secret)));

  static String _name(ConnectionKind kind) => kind.name.toUpperCase();

  static String? _orNull(String secret) =>
      secret.trim().isEmpty ? null : secret;
}

final connectionsRepositoryProvider = Provider<ConnectionsRepository>(
    (ref) => ConnectionsRepository(ref.watch(connectionsApiProvider)));
