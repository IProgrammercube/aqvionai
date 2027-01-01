import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/activity/view/activity_screen.dart';
import 'package:aqvionai/features/build/view/build_screen.dart';
import 'package:aqvionai/features/build/view/stack_screen.dart';
import 'package:aqvionai/features/docker/view/docker_screen.dart';
import 'package:aqvionai/features/files/view/file_manager_screen.dart';
import 'package:aqvionai/features/installer/view/installer_screen.dart';
import 'package:aqvionai/features/services/view/services_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';
import 'package:aqvionai/features/workspace/view/workspace_bar.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Shows the app, or one of the open server screens in front of it. The others
/// stay alive behind it, so nothing in them is lost.
class WorkspaceHost extends ConsumerStatefulWidget {
  const WorkspaceHost({super.key, required this.app});

  final Widget app;

  @override
  ConsumerState<WorkspaceHost> createState() => WorkspaceHostState();
}

class WorkspaceHostState extends ConsumerState<WorkspaceHost> {
  final _navigators = {
    for (final kind in WorkKind.values) kind: GlobalKey<NavigatorState>(),
  };

  /// The back button of the device. Returns false if no server screen is in
  /// front.
  Future<bool> handleBack() async {
    final active = ref.read(workspaceProvider).active;
    if (active == null) return false;
    await _navigators[active]!.currentState?.maybePop();
    return true;
  }

  static Widget _screen(WorkWindow window) {
    final (:kind, :server, :request) = window;
    return switch (kind) {
      WorkKind.terminal => TerminalScreen(server: server, request: request),
      WorkKind.files => FileManagerScreen(server: server!, request: request),
      WorkKind.activity => ActivityScreen(server: server!, request: request),
      WorkKind.services => ServicesScreen(server: server!, request: request),
      WorkKind.installer => InstallerScreen(server: server!, request: request),
      WorkKind.docker => DockerScreen(server: server!, request: request),
      WorkKind.build => BuildScreen(server: server!, request: request),
      WorkKind.stack => StackScreen(server: server!, request: request),
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(workspaceProvider);
    final media = MediaQuery.of(context);
    // The keyboard of a phone needs the room.
    final hasBar = state.windows.isNotEmpty && media.viewInsets.bottom == 0;
    return Column(
      children: [
        Expanded(
          child: MediaQuery(
            data: hasBar
                ? media
                    .removePadding(removeBottom: true)
                    .removeViewPadding(removeBottom: true)
                : media,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _Layer(
                  key: const ValueKey('app'),
                  isVisible: state.active == null,
                  child: widget.app,
                ),
                for (final window in state.windows)
                  _Layer(
                    key: ValueKey(window.kind),
                    isVisible: state.active == window.kind,
                    child: _Window(
                      navigatorKey: _navigators[window.kind]!,
                      child: _screen(window),
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (hasBar) const WorkspaceBar(),
      ],
    );
  }
}

/// Keeps its child alive while hidden, but without focus and animations.
class _Layer extends StatelessWidget {
  const _Layer({super.key, required this.isVisible, required this.child});

  final bool isVisible;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
        offstage: !isVisible,
        child: TickerMode(
          enabled: isVisible,
          child: ExcludeFocus(excluding: !isVisible, child: child),
        ),
      );
}

/// Has its own navigator and messages, so that dialogs, further screens and
/// notices of one server screen stay with it.
class _Window extends StatelessWidget {
  const _Window({required this.navigatorKey, required this.child});

  final GlobalKey<NavigatorState> navigatorKey;
  final Widget child;

  @override
  Widget build(BuildContext context) => HeroControllerScope.none(
        child: ScaffoldMessenger(
          child: Navigator(
            key: navigatorKey,
            pages: [MaterialPage(child: child)],
            onDidRemovePage: (_) {},
          ),
        ),
      );
}
