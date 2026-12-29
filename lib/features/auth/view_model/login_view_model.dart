import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/view_model/session_view_model.dart';

part 'login_view_model.freezed.dart';

@freezed
abstract class LoginState with _$LoginState {
  const factory LoginState({
    @Default(false) bool isLoading,
    String? error,
  }) = _LoginState;
}

class LoginViewModel extends Notifier<LoginState> {
  @override
  LoginState build() => const LoginState();

  /// Returns whether the login succeeded.
  Future<bool> login(String username, String password) async {
    if (state.isLoading) return false;
    state = const LoginState(isLoading: true);
    if (username.trim().isEmpty || password.isEmpty) {
      state = const LoginState(error: 'Enter your username or email, and your password');
      return false;
    }
    try {
      await ref.read(sessionProvider.notifier).login(username.trim(), password);
      if (ref.mounted) state = const LoginState();
      return true;
    } on ApiException catch (e) {
      if (ref.mounted) state = LoginState(error: e.message);
      return false;
    }
  }
}

final loginViewModelProvider =
    NotifierProvider.autoDispose<LoginViewModel, LoginState>(
        LoginViewModel.new);
