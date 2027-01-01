import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

const _background = Color(0xFF0B1120);
const _active = Color(0xFF4F46E5);
const _text = Color(0xFFE2E8F0);

/// Switches between the app and the open server screens. It is outside every
/// navigator, so it can't have tooltips or menus.
class WorkspaceBar extends ConsumerWidget {
  const WorkspaceBar({super.key});

  static const _items = {
    WorkKind.terminal: (Icons.terminal_rounded, 'Terminal'),
    WorkKind.files: (Icons.folder_rounded, 'Files'),
    WorkKind.activity: (Icons.bar_chart_rounded, 'Activity'),
    WorkKind.services: (Icons.miscellaneous_services_rounded, 'Services'),
    WorkKind.installer: (Icons.inventory_2_rounded, 'Installer'),
    WorkKind.docker: (Icons.directions_boat_filled, 'Docker'),
    WorkKind.build: (Icons.build_rounded, 'Build'),
    WorkKind.stack: (Icons.account_tree_rounded, 'Multiple'),
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workspaceProvider);
    final workspace = ref.read(workspaceProvider.notifier);
    return Material(
      color: _background,
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 48,
          width: double.infinity,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 6,
              children: [
                _BarButton(
                  icon: Icons.home_rounded,
                  label: 'Home',
                  isActive: state.active == null,
                  onTap: workspace.minimize,
                ),
                for (final window in state.windows)
                  _BarButton(
                    icon: _items[window.kind]!.$1,
                    label: _items[window.kind]!.$2,
                    isActive: state.active == window.kind,
                    onTap: () => workspace.open(window.kind),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: isActive,
        child: Material(
          color: isActive ? _active : const Color(0xFF1E293B),
          borderRadius: BorderRadius.circular(9),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            // A click must not take the keyboard away from a terminal.
            canRequestFocus: false,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 13),
              child: Row(
                spacing: 7,
                children: [
                  Icon(icon, size: 18, color: isActive ? Colors.white : _text),
                  Text(label,
                      style: TextStyle(
                          color: isActive ? Colors.white : _text,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
        ),
      );
}
