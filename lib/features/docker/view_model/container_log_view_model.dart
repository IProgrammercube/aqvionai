import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/docker/view_model/docker_view_model.dart';

part 'container_log_view_model.freezed.dart';

/// The log of a container of the server in a tab.
typedef ContainerLogId = ({int tabId, String containerId});

@freezed
abstract class ContainerLogState with _$ContainerLogState {
  const factory ContainerLogState({
    /// Oldest first.
    @Default(<String>[]) List<String> lines,
    @Default(false) bool isLive,
    String? problem,
  }) = _ContainerLogState;
}

/// Follows the log of a container.
class ContainerLogViewModel extends Notifier<ContainerLogState> {
  ContainerLogViewModel(this.id);

  static const maxLines = 5000;

  /// Busy logs would otherwise redraw the screen for every line.
  static const _pause = Duration(milliseconds: 150);

  final ContainerLogId id;

  SshProcess? _process;
  final List<String> _arrived = [];
  Timer? _timer;

  @override
  ContainerLogState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _process?.stop();
    });
    return const ContainerLogState();
  }

  Future<void> open() async {
    _process?.stop();
    _process = null;
    _arrived.clear();
    final docker =
        ref.read(dockerViewModelProvider(id.tabId).notifier).serverDocker;
    if (docker == null) {
      state = const ContainerLogState(
          problem: 'Not connected. Go back and reconnect to the server.');
      return;
    }
    state = const ContainerLogState();
    final SshProcess process;
    try {
      process = await docker.followLog(id.containerId);
    } on SshException catch (e) {
      if (ref.mounted) state = state.copyWith(problem: e.message);
      return;
    }
    if (!ref.mounted || _process != null) return process.stop();
    _process = process;
    state = state.copyWith(isLive: true);
    serverLines(process.output).listen((line) {
      if (_process != process) return;
      _arrived.add(cleanServerText(line));
      _timer ??= Timer(_pause, _showArrived);
    }, onError: (_) {}, onDone: () {
      if (!ref.mounted || _process != process) return;
      _showArrived();
      state = state.copyWith(isLive: false);
    });
  }

  void _showArrived() {
    _timer?.cancel();
    _timer = null;
    if (!ref.mounted || _arrived.isEmpty) return;
    final lines = [...state.lines, ..._arrived];
    _arrived.clear();
    state = state.copyWith(
        lines: lines.length > maxLines
            ? lines.sublist(lines.length - maxLines)
            : lines);
  }
}

final containerLogViewModelProvider = NotifierProvider.autoDispose
    .family<ContainerLogViewModel, ContainerLogState, ContainerLogId>(
        ContainerLogViewModel.new);
