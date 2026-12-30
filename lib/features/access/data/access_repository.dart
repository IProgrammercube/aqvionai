import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/features/access/data/access_api.dart';
import 'package:aqvionai/features/access/model/access_request.dart';

class AccessRepository {
  AccessRepository(this._api, this._session);

  final AccessApi _api;
  final SessionStore _session;

  /// False once the login has run out. Asking the backend then would end the
  /// session, and with it every open terminal.
  bool get canAskInBackground => !_session.hasRunOut;

  Future<void> ask(int serverId,
          {required String projectName, required String reason}) =>
      guardApiCall(() => _api.ask(serverId, projectName, reason));

  Future<List<AccessRequest>> list() => guardApiCall(_api.list);

  Future<List<AccessRequest>> listOwn() => guardApiCall(_api.listOwn);

  /// Marks the user's decisions made up to [until] as seen.
  Future<void> markSeen(DateTime until) =>
      guardApiCall(() => _api.markSeen(until.toUtc().toIso8601String()));

  Future<void> decide(int id, {required bool approve}) =>
      guardApiCall(() => approve ? _api.approve(id) : _api.decline(id));
}

final accessRepositoryProvider = Provider<AccessRepository>((ref) =>
    AccessRepository(
        ref.watch(accessApiProvider), ref.watch(sessionStoreProvider)));
