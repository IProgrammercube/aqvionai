import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/storage/local_files.dart';
import 'package:aqvionai/features/services/data/server_services.dart';
import 'package:aqvionai/features/services/model/server_service.dart';
import 'package:aqvionai/features/services/view_model/services_view_model.dart';

part 'log_view_model.freezed.dart';

/// A log of the server in a tab. Without a service, the one of the server.
typedef LogId = ({int tabId, String? service});

@freezed
abstract class LogState with _$LogState {
  const factory LogState({
    /// The latest [LogViewModel.maxLines], oldest first.
    @Default(<LogLine>[]) List<LogLine> lines,

    /// Log files that the service writes itself.
    @Default(<String>[]) List<String> files,

    /// The one that is shown. Null for the server's own log.
    String? file,

    /// Whether new lines are arriving.
    @Default(false) bool isLive,
    String? problem,
    @Default(false) bool isDownloading,
  }) = _LogState;
}

/// Follows a log.
class LogViewModel extends Notifier<LogState> {
  LogViewModel(this.id);

  static const maxLines = 5000;

  /// Busy logs would otherwise redraw the screen for every line.
  static const _pause = Duration(milliseconds: 150);

  final LogId id;

  LiveLog? _log;
  SshProcess? _download;
  final List<LogLine> _arrived = [];
  Timer? _timer;

  ServerServices? get _services =>
      ref.read(servicesViewModelProvider(id.tabId).notifier).serverServices;

  @override
  LogState build() {
    ref.onDispose(() {
      _timer?.cancel();
      _log?.stop();
      _download?.stop();
    });
    return const LogState();
  }

  Future<void> open() async {
    await Future.wait([_follow(), _findFiles()]);
  }

  Future<void> _findFiles() async {
    final service = id.service;
    if (service == null) return;
    try {
      final files = await _services?.logFiles(service);
      if (files != null && ref.mounted) state = state.copyWith(files: files);
    } on SshException {
      // The server's own log is still there.
    }
  }

  Future<void> showFile(String? file) async {
    if (file == state.file) return;
    state = state.copyWith(file: file);
    await _follow();
  }

  /// Starts again after the log has ended.
  Future<void> reopen() => _follow();

  Future<void> _follow() async {
    _log?.stop();
    _log = null;
    _timer?.cancel();
    _timer = null;
    _arrived.clear();
    final file = state.file;
    state = state.copyWith(lines: const [], problem: null, isLive: false);
    final services = _services;
    if (services == null) {
      state = state.copyWith(
          problem: 'Not connected. Go back and reconnect to the server.');
      return;
    }
    final LiveLog log;
    try {
      log = await services.follow(service: id.service, file: file);
    } on SshException catch (e) {
      if (ref.mounted) state = state.copyWith(problem: e.message);
      return;
    }
    // The user may have left or chosen another file meanwhile.
    if (!ref.mounted || state.file != file || _log != null) return log.stop();
    _log = log;
    state = state.copyWith(isLive: true);
    log.lines.listen((line) {
      if (_log != log) return;
      _arrived.add(line);
      _timer ??= Timer(_pause, _showArrived);
    }, onError: (_) {}, onDone: () {
      if (!ref.mounted || _log != log) return;
      _showArrived();
      state = state.copyWith(
          isLive: false, problem: 'The live log has ended.');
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

  /// Returns the name of the saved file, or null if the user cancelled.
  /// Throws an [SshException] if it fails.
  Future<String?> download(LogPeriod period) async {
    final services = _services;
    if (services == null) {
      throw const SshException('Not connected to the server.');
    }
    if (state.isDownloading) return null;
    final file = state.file;
    final name = file == null
        ? '${(id.service ?? 'server').replaceAll(RegExp(r'[^\w.@-]'), '_')}.log'
        : '${id.service}-${file.split('/').last.replaceFirst('_log', '.log')}';
    var isCancelled = false;
    Stream<List<int>> data() async* {
      final process = _download = await services.export(
          service: id.service, file: file, period: period);
      yield* process.output;
      final result = await process.result;
      if (result.exitCode == 0) return;
      isCancelled = _download == null;
      throw const SshException('The log could not be downloaded completely.');
    }

    state = state.copyWith(isDownloading: true);
    try {
      return await ref.read(localFilesProvider).save(name, data())
          ? name
          : null;
    } on SshException {
      if (isCancelled) return null;
      rethrow;
    } on FileSystemException catch (e) {
      throw SshException('The file could not be saved. ${e.message}');
    } finally {
      _download?.stop();
      _download = null;
      if (ref.mounted) state = state.copyWith(isDownloading: false);
    }
  }

  void cancelDownload() {
    _download?.stop();
    _download = null;
  }
}

final logViewModelProvider = NotifierProvider.autoDispose
    .family<LogViewModel, LogState, LogId>(LogViewModel.new);
