import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import 'package:aqvionai/features/servers/model/saved_server.dart';

part 'workspace_view_model.freezed.dart';

/// The screens that work on servers. Each is open at most once, with a tab per
/// server.
enum WorkKind { terminal, files, activity, services, installer, docker, build, stack }

/// [server] was the last one asked for; [request] grows each time, so that the
/// screen can tell when to show it.
typedef WorkWindow = ({WorkKind kind, SavedServer? server, int request});

@freezed
abstract class WorkspaceState with _$WorkspaceState {
  const factory WorkspaceState({
    /// In the order they were opened. All keep running.
    @Default(<WorkWindow>[]) List<WorkWindow> windows,

    /// The one on screen. Null while the user is in the rest of the app.
    WorkKind? active,
  }) = _WorkspaceState;

  const WorkspaceState._();

  bool isOpen(WorkKind kind) => windows.any((w) => w.kind == kind);
}

/// Keeps the user's terminals and other server screens open while they use
/// something else.
class WorkspaceViewModel extends Notifier<WorkspaceState> {
  @override
  WorkspaceState build() => const WorkspaceState();

  /// Brings a screen to the front, and opens it first if needed. With a
  /// [server], its tab is shown.
  void open(WorkKind kind, {SavedServer? server}) {
    final windows = [...state.windows];
    final index = windows.indexWhere((w) => w.kind == kind);
    if (index < 0) {
      windows.add((kind: kind, server: server, request: 0));
    } else if (server != null) {
      windows[index] = (
        kind: kind,
        server: server,
        request: windows[index].request + 1,
      );
    }
    state = WorkspaceState(windows: windows, active: kind);
  }

  /// Returns to the rest of the app. Everything stays open.
  void minimize() => state = state.copyWith(active: null);

  void close(WorkKind kind) => state = WorkspaceState(
        windows: [
          for (final window in state.windows)
            if (window.kind != kind) window,
        ],
        active: state.active == kind ? null : state.active,
      );

  void closeAll() => state = const WorkspaceState();
}

final workspaceProvider =
    NotifierProvider<WorkspaceViewModel, WorkspaceState>(
        WorkspaceViewModel.new);
