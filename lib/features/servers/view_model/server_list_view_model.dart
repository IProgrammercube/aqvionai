import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/servers/data/server_repository.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

/// The signed-in user's saved servers. Discarded when the list closes, so one
/// user's servers are never shown to the next.
class ServerListViewModel extends AsyncNotifier<List<SavedServer>> {
  @override
  Future<List<SavedServer>> build() =>
      ref.watch(serverRepositoryProvider).list();

  Future<void> refresh() async {
    final result =
        await AsyncValue.guard(ref.read(serverRepositoryProvider).list);
    if (ref.mounted) state = result;
  }

  /// Throws an ApiException if the server can't be removed.
  Future<void> delete(SavedServer server) async {
    try {
      await ref.read(serverRepositoryProvider).delete(server.id!);
    } finally {
      if (ref.mounted) await refresh();
    }
  }
}

final serverListViewModelProvider =
    AsyncNotifierProvider.autoDispose<ServerListViewModel, List<SavedServer>>(
        ServerListViewModel.new);
