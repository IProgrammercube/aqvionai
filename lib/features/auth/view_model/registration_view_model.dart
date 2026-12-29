import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/data/auth_repository.dart';
import 'package:aqvionai/features/auth/model/registration.dart';

part 'registration_view_model.freezed.dart';

@freezed
abstract class RegistrationState with _$RegistrationState {
  const factory RegistrationState({
    @Default(false) bool isLoading,
    String? error,

    /// The new account's address, once the registration was accepted.
    String? registeredEmail,

    /// Whether that address must be confirmed before logging in.
    @Default(true) bool confirmationRequired,

    /// Whether another confirmation link was requested.
    @Default(false) bool linkRenewed,
  }) = _RegistrationState;
}

class RegistrationViewModel extends Notifier<RegistrationState> {
  @override
  RegistrationState build() => const RegistrationState();

  Future<void> register(RegistrationRequest request) => _run(() async {
        final response =
            await ref.read(authRepositoryProvider).register(request);
        return RegistrationState(
          registeredEmail: request.email,
          confirmationRequired: response.confirmationRequired,
        );
      });

  Future<void> resendLink() => _run(() async {
        final email = state.registeredEmail!;
        await ref.read(authRepositoryProvider).resendConfirmation(email);
        return RegistrationState(registeredEmail: email, linkRenewed: true);
      });

  Future<void> _run(Future<RegistrationState> Function() action) async {
    if (state.isLoading) return;
    state = state.copyWith(isLoading: true, error: null);
    try {
      final done = await action();
      if (ref.mounted) state = done;
    } on ApiException catch (e) {
      if (!ref.mounted) return;
      final fields = [
        for (final MapEntry(:key, :value) in e.fieldErrors.entries)
          '$key $value',
      ];
      state = state.copyWith(
          isLoading: false,
          error: fields.isEmpty ? e.message : fields.join(', '));
    }
  }
}

final registrationViewModelProvider =
    NotifierProvider.autoDispose<RegistrationViewModel, RegistrationState>(
        RegistrationViewModel.new);
