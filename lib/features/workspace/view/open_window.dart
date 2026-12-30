import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/view/server_picker_dialog.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Returns to the screen if it is already open. Otherwise it asks for a server
/// and opens it. Only the terminal can do without one, and not for users who
/// need an admin's approval to connect.
Future<void> openWindow(NavigatorState navigator, WorkKind kind) async {
  final container =
      ProviderScope.containerOf(navigator.context, listen: false);
  final workspace = container.read(workspaceProvider.notifier);
  final isTerminal = kind == WorkKind.terminal;
  final canManage =
      container.read(accountProvider).value?.canManageServers ?? false;
  if (isTerminal && canManage ||
      container.read(workspaceProvider).isOpen(kind)) {
    return workspace.open(kind);
  }
  final choice =
      await chooseServer(navigator, filesTheme, allowManual: isTerminal);
  if (choice != null) workspace.open(kind, server: choice.server);
}
