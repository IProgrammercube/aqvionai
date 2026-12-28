import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/view/server_picker_dialog.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Returns to the screen if it is already open. Otherwise it asks for a server
/// and opens it. Only the terminal can do without one.
Future<void> openWindow(NavigatorState navigator, WorkKind kind) async {
  final container =
      ProviderScope.containerOf(navigator.context, listen: false);
  final workspace = container.read(workspaceProvider.notifier);
  if (kind == WorkKind.terminal ||
      container.read(workspaceProvider).isOpen(kind)) {
    return workspace.open(kind);
  }
  final server = await chooseServer(navigator, filesTheme);
  if (server != null) workspace.open(kind, server: server);
}
