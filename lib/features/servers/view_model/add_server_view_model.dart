import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/data/server_repository.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

part 'add_server_view_model.freezed.dart';

@freezed
abstract class AddServerState with _$AddServerState {
  const factory AddServerState({
    @Default(0) int step,
    @Default(false) bool isSaving,
    @Default(false) bool testConnection,
    @Default('') String connectionStatus,
    String? error,
  }) = _AddServerState;
}

class AddServerViewModel extends Notifier<AddServerState> {
  static const detailsStep = 0;
  static const authenticationStep = 1;
  static const lastStep = 2;

  @override
  AddServerState build() => const AddServerState();

  void goToStep(int step) => state = state.copyWith(step: step);

  Future<String?> pickKeyFile() => ref.read(sshServiceProvider).pickKeyFile();

  /// Saves the server in the backend. Returns whether it was saved.
  Future<bool> save(SavedServer server) async {
    if (state.isSaving) return false;
    state = state.copyWith(isSaving: true, error: null);
    try {
      await ref.read(serverRepositoryProvider).create(server);
      return true;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      final fields = e.fieldErrors;
      state = state.copyWith(
        isSaving: false,
        step: fields.isEmpty ? state.step : _stepFor(fields.keys),
        error: fields.isEmpty
            ? e.message
            : fields.entries.map((f) => '${f.key}: ${f.value}').join('\n'),
      );
      return false;
    }
  }

  static int _stepFor(Iterable<String> fields) =>
      fields.every((field) => field == 'username')
          ? authenticationStep
          : detailsStep;

  /// Turns the connection test on or off. Turning it on runs the test.
  /// The key is only read on this device; it is never sent to the backend.
  Future<void> setTestConnection(
    bool enabled, {
    required String host,
    required String port,
    required String username,
    required String keyPath,
  }) async {
    state = state.copyWith(testConnection: enabled, connectionStatus: '');
    if (!enabled) return;
    final status = await _test(host, port, username, keyPath);
    if (ref.mounted && state.testConnection) {
      state = state.copyWith(connectionStatus: status);
    }
  }

  Future<String> _test(
      String host, String port, String username, String keyPath) async {
    if (host.isEmpty || username.isEmpty || keyPath.isEmpty) {
      return '❌ Missing host/user/SSH key';
    }
    try {
      final connection = await ref.read(sshServiceProvider).connect(
          host: host,
          port: int.parse(port),
          username: username,
          keyPath: keyPath);
      connection.close();
      return '✅ Test connection successful';
    } catch (e) {
      return '❌ Connection failed: $e';
    }
  }
}

final addServerViewModelProvider =
    NotifierProvider.autoDispose<AddServerViewModel, AddServerState>(
        AddServerViewModel.new);
