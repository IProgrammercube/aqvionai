import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/data/auth_repository.dart';

enum SessionStatus { signedOut, signedIn, expired }

/// Whether the user is signed in to the app. main.dart returns to login when this ends.
class SessionViewModel extends AsyncNotifier<SessionStatus> {
  @override
  Future<SessionStatus> build() async {
    final repository = ref.watch(authRepositoryProvider);
    final subscription = repository.onSessionExpired
        .listen((_) => state = const AsyncData(SessionStatus.expired));
    ref.onDispose(subscription.cancel);
    return await repository.restoreSession()
        ? SessionStatus.signedIn
        : SessionStatus.signedOut;
  }

  /// Throws an ApiException if the login fails.
  Future<void> login(String username, String password) async {
    await ref.read(authRepositoryProvider).login(username, password);
    state = const AsyncData(SessionStatus.signedIn);
  }

  Future<void> logout() async {
    await ref.read(authRepositoryProvider).logout();
    state = const AsyncData(SessionStatus.signedOut);
  }
}

final sessionProvider =
    AsyncNotifierProvider<SessionViewModel, SessionStatus>(SessionViewModel.new);
