import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/data/server_repository.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

part 'add_server_view_model.freezed.dart';

typedef ConnectionTest = ({bool succeeded, String message});

@freezed
abstract class AddServerState with _$AddServerState {
  const factory AddServerState({
    @Default(0) int step,
    @Default(false) bool isSaving,
    @Default(false) bool isTesting,

    /// Result of the last connection test. Null before a test.
    ConnectionTest? connectionTest,
    String? error,
  }) = _AddServerState;
}

class AddServerViewModel extends Notifier<AddServerState> {
  static const detailsStep = 0;
  static const cloudStep = 1;
  static const keyStep = 2;
  static const lastStep = keyStep;

  @override
  AddServerState build() => const AddServerState();

  void goToStep(int step) => state = state.copyWith(step: step);

  Future<String?> pickKeyFile() => ref.read(sshServiceProvider).pickKeyFile();

  /// Clears a test result that no longer matches the entered details.
  void clearConnectionTest() => state = state.copyWith(connectionTest: null);

  /// Saves the server, and its key if [keyPath] is given, in the backend.
  /// Returns whether it was saved.
  Future<bool> save(SavedServer server, {String? keyPath}) async {
    if (state.isSaving) return false;
    state = state.copyWith(isSaving: true, error: null);
    try {
      final key = keyPath == null
          ? null
          : await ref.read(sshServiceProvider).readKeyFile(keyPath);
      if (!ref.mounted) return false;
      await ref.read(serverRepositoryProvider).create(server, key: key);
      return true;
    } on FormatException catch (e) {
      if (ref.mounted) {
        state =
            state.copyWith(isSaving: false, step: keyStep, error: e.message);
      }
      return false;
    } on ApiException catch (e) {
      if (!ref.mounted) return false;
      final fields = e.fieldErrors;
      state = state.copyWith(
        isSaving: false,
        step: fields.isEmpty
            ? state.step
            : fields.keys.map(_stepFor).reduce((a, b) => a < b ? a : b),
        error: fields.isEmpty
            ? e.message
            : fields.entries.map((f) => '${f.key}: ${f.value}').join('\n'),
      );
      return false;
    }
  }

  static int _stepFor(String field) {
    if (field.startsWith('cloud')) return cloudStep;
    if (field == 'username' || field.startsWith('sshKey')) return keyStep;
    return detailsStep;
  }

  /// Connects from this device with the chosen key, then disconnects.
  Future<void> testConnection({
    required String host,
    required String port,
    required String username,
    required String? keyPath,
  }) async {
    if (state.isTesting) return;
    state = state.copyWith(isTesting: true, connectionTest: null);
    final result = await _test(host, int.tryParse(port), username, keyPath);
    if (ref.mounted) {
      state = state.copyWith(isTesting: false, connectionTest: result);
    }
  }

  Future<ConnectionTest> _test(
      String host, int? port, String username, String? keyPath) async {
    if (host.isEmpty || port == null || username.isEmpty || keyPath == null) {
      return (
        succeeded: false,
        message: 'Enter the host, port and username, and choose a key first.',
      );
    }
    try {
      final service = ref.read(sshServiceProvider);
      final connection = await service.connect(
        host: host,
        port: port,
        username: username,
        key: await service.readKeyFile(keyPath),
      );
      connection.close();
      return (succeeded: true, message: 'Connection successful.');
    } on FormatException catch (e) {
      return (succeeded: false, message: e.message);
    } catch (e) {
      return (succeeded: false, message: '$e');
    }
  }
}

final addServerViewModelProvider =
    NotifierProvider.autoDispose<AddServerViewModel, AddServerState>(
        AddServerViewModel.new);
