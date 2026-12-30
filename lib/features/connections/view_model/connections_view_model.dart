import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/connections/data/connections_repository.dart';
import 'package:aqvionai/features/connections/model/connection.dart';

typedef Connections = Map<ConnectionKind, SavedConnection>;

/// The saved connections, without passwords and tokens. All methods throw an
/// ApiException if they fail.
class ConnectionsViewModel extends AsyncNotifier<Connections> {
  @override
  Future<Connections> build() async => {
        for (final connection
            in await ref.watch(connectionsRepositoryProvider).list())
          connection.kind: connection,
      };

  Future<void> save(ConnectionKind kind, Map<String, String> details,
      String secret) async {
    final saved = await ref
        .read(connectionsRepositoryProvider)
        .save(kind, details, secret);
    if (ref.mounted) state = AsyncData({...?state.value, kind: saved});
  }

  Future<void> remove(ConnectionKind kind) async {
    await ref.read(connectionsRepositoryProvider).delete(kind);
    if (ref.mounted) state = AsyncData({...?state.value}..remove(kind));
  }

  /// Tries a login without saving it.
  Future<ConnectionTest> test(ConnectionKind kind, Map<String, String> details,
          String secret) =>
      ref.read(connectionsRepositoryProvider).test(kind, details, secret);
}

final connectionsViewModelProvider =
    AsyncNotifierProvider.autoDispose<ConnectionsViewModel, Connections>(
        ConnectionsViewModel.new);
