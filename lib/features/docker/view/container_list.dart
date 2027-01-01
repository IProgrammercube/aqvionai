import 'package:flutter/material.dart';

import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// A box with containers, one below the other.
class ContainerSection extends StatelessWidget {
  const ContainerSection(
      {super.key,
      required this.title,
      required this.empty,
      required this.rows,
      this.action});

  final String title;

  /// Shown without [rows].
  final String empty;
  final List<ContainerRow> rows;

  /// A button for all of them, next to the title.
  final Widget? action;

  @override
  Widget build(BuildContext context) => InstallerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [Text(title, style: installerTitle), ?action],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: activityLine),
            if (rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child:
                    Text(empty, style: const TextStyle(color: installerMuted)),
              ),
            for (final (i, row) in rows.indexed) ...[
              if (i > 0) const Divider(height: 1, color: activityLine),
              row,
            ],
          ],
        ),
      );
}

/// One container and what can be done with it.
class ContainerRow extends StatelessWidget {
  const ContainerRow({
    super.key,
    required this.container,
    required this.isBusy,
    required this.isEnabled,
    required this.canUpdate,
    required this.canDelete,
    required this.onLog,
    required this.onUpdate,
    required this.onControl,
  });

  final DockerContainer container;
  final bool isBusy;
  final bool isEnabled;
  final bool canUpdate;
  final bool canDelete;
  final VoidCallback onLog;
  final VoidCallback onUpdate;
  final ValueChanged<ContainerAction> onControl;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: LayoutBuilder(
          builder: (_, constraints) => constraints.maxWidth >= 720
              ? Row(
                  spacing: 16,
                  children: [
                    Expanded(child: _about()),
                    _StateLabel(state: container.state),
                    _buttons(),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 12,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Expanded(child: _about()),
                        _StateLabel(state: container.state),
                      ],
                    ),
                    _buttons(),
                  ],
                ),
        ),
      );

  Widget _about() {
    const muted = TextStyle(color: installerMuted, fontSize: 13.5, height: 1.5);
    final DockerContainer(:state, :version, :ports) = container;
    final use = [
      if (container.age case final age?
          when state != ContainerState.restarting)
        state.isActive
            ? 'Since ${formatUptime(age)}'
            : 'Stopped ${formatUptime(age)} ago',
      if (container.cpu case final cpu?) 'CPU $cpu',
      if (container.memory case final memory?) 'memory $memory',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(container.name,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        Text(
            [
              container.image,
              if (version.isNotEmpty) 'version $version',
              ports.isEmpty ? 'no open port' : 'port ${ports.join(', ')}',
            ].join(' · '),
            style: muted),
        if (use.isNotEmpty) Text(use.join(' · '), style: muted),
        if (container.problem case final problem?)
          Text(problem, style: muted.copyWith(color: filesRed)),
        if (container.lastLine case final line?)
          Text('Last message: $line',
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: muted.copyWith(color: filesRed)),
      ],
    );
  }

  Widget _buttons() {
    final state = container.state;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (isBusy)
          const SizedBox.square(
              dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)),
        OutlinedButton(
          onPressed: isEnabled ? onLog : null,
          child: Text(container.problem == null ? 'Logs' : 'See why'),
        ),
        if (container.publishing != null && canUpdate)
          _button('Update', onUpdate),
        if (state.isActive) ...[
          _action('Restart', ContainerAction.restart),
          _action('Stop', ContainerAction.stop),
        ] else
          _action(state == ContainerState.paused ? 'Continue' : 'Start',
              ContainerAction.start),
        if (state.canBeDeleted && canDelete)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(foregroundColor: filesRed),
            onPressed: isEnabled && !isBusy
                ? () => onControl(ContainerAction.remove)
                : null,
            icon: const Icon(Icons.delete_outline_rounded, size: 18),
            label: const Text('Delete'),
          ),
      ],
    );
  }

  Widget _action(String label, ContainerAction action) =>
      _button(label, () => onControl(action));

  Widget _button(String label, VoidCallback onPressed) => OutlinedButton(
        onPressed: isEnabled && !isBusy ? onPressed : null,
        child: Text(label),
      );
}

class _StateLabel extends StatelessWidget {
  const _StateLabel({required this.state});

  final ContainerState state;

  @override
  Widget build(BuildContext context) {
    final (background, color) = switch (state) {
      ContainerState.running => (const Color(0xFFDCFCE7), installerGreen),
      ContainerState.stopped ||
      ContainerState.paused =>
        (const Color(0xFFE2E8F0), installerMuted),
      _ => (const Color(0xFFFEE2E2), filesRed),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(8)),
      child: Text(state.label,
          style: TextStyle(
              color: color, fontSize: 13, fontWeight: FontWeight.w600)),
    );
  }
}
