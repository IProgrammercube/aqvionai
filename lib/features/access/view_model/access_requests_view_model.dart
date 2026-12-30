import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/access/data/access_repository.dart';
import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

/// The requests of an organisation's users, for its admin and sub-admins. Looks
/// for new ones by itself while something shows them.
class AccessRequestsViewModel extends AsyncNotifier<List<AccessRequest>> {
  static const interval = Duration(seconds: 30);

  AccessRepository get _repository => ref.read(accessRepositoryProvider);

  @override
  Future<List<AccessRequest>> build() {
    final timer = Timer.periodic(interval, (_) => _look());
    ref.onDispose(timer.cancel);
    return ref.watch(accessRepositoryProvider).list();
  }

  /// Keeps what is shown if the backend can't be reached for a moment.
  Future<void> _look() async {
    if (!_repository.canAskInBackground) return;
    try {
      final requests = await _repository.list();
      if (ref.mounted) state = AsyncData(requests);
    } on ApiException {
      return;
    }
  }

  Future<void> refresh() async {
    final result = await AsyncValue.guard(_repository.list);
    if (ref.mounted) state = result;
  }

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
