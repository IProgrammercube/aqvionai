import 'dart:async';

import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/access/data/access_repository.dart';
import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';

/// Requests that are looked up again by themselves while something shows them.
abstract class _RequestsViewModel extends AsyncNotifier<List<AccessRequest>> {
  static const interval = Duration(seconds: 30);

  AccessRepository get _repository => ref.read(accessRepositoryProvider);

  Future<List<AccessRequest>> _load();

  @override
  Future<List<AccessRequest>> build() {
    final timer = Timer.periodic(interval, (_) => _look());
    ref.onDispose(timer.cancel);
    ref.watch(accessRepositoryProvider);
    return _load();
  }

  /// Keeps what is shown if the backend can't be reached for a moment.
  Future<void> _look() async {
    if (!_repository.canAskInBackground) return;
    try {
      final requests = await _load();
      if (ref.mounted) state = AsyncData(requests);
    } on ApiException {
      return;
    }
  }

  Future<void> refresh() async {
    final result = await AsyncValue.guard(_load);
    if (ref.mounted) state = result;
  }
}

/// The requests of an organisation's users, for its admin and sub-admins.
class AccessRequestsViewModel extends _RequestsViewModel {
  @override
  Future<List<AccessRequest>> _load() => _repository.list();

  /// Declining an approved request takes the access away again. Throws an
  /// ApiException if it fails.
  Future<void> decide(AccessRequest request, {required bool approve}) async {
    try {
      await _repository.decide(request.id, approve: approve);
    } finally {
      if (ref.mounted) await refresh();
    }
  }
}

final accessRequestsProvider = AsyncNotifierProvider.autoDispose<
    AccessRequestsViewModel, List<AccessRequest>>(AccessRequestsViewModel.new);

/// The signed-in user's own requests.
class MyRequestsViewModel extends _RequestsViewModel {
  @override
  Future<List<AccessRequest>> _load() async {
    final before = state.value;
    final requests = await _repository.listOwn();
    // An open server list then shows Connect without a refresh.
    if (ref.mounted &&
        before != null &&
        !setEquals(_decisions(before), _decisions(requests)) &&
        ref.read(serverListViewModelProvider.exists)) {
      unawaited(ref.read(serverListViewModelProvider.notifier).refresh());
    }
    return requests;
  }

  static Set<(int, DateTime?)> _decisions(List<AccessRequest> requests) =>
      {for (final request in requests) (request.id, request.decidedAt)};

  /// Marks the decisions shown now as seen. If that fails, they stay new.
  Future<void> markSeen() async {
    final latest = [
      for (final request in state.value ?? const <AccessRequest>[])
        if (!request.seen) ?request.decidedAt,
    ];
    if (latest.isEmpty) return;
    try {
      await _repository
          .markSeen(latest.reduce((a, b) => a.isAfter(b) ? a : b));
      final requests = await _repository.listOwn();
      if (ref.mounted) state = AsyncData(requests);
    } on ApiException {
      return;
    }
  }
}

final myRequestsProvider = AsyncNotifierProvider.autoDispose<
    MyRequestsViewModel, List<AccessRequest>>(MyRequestsViewModel.new);

/// How many decisions the user has not seen yet.
final newDecisionsProvider = Provider.autoDispose<int>((ref) =>
    ref
        .watch(myRequestsProvider)
        .value
        ?.where((request) => !request.seen)
        .length ??
    0);

/// How many requests wait for a decision.
final waitingRequestsProvider = Provider.autoDispose<int>((ref) =>
    ref
        .watch(accessRequestsProvider)
        .value
        ?.where((request) => request.status == ServerAccess.pending)
        .length ??
    0);

/// Asks for access to a server. Throws an ApiException if it fails.
final askForAccessProvider = Provider<
    Future<void> Function(int serverId,
        {required String projectName,
        required String reason})>((ref) => ref.watch(accessRepositoryProvider).ask);
