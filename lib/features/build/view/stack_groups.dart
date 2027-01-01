import 'package:flutter/material.dart';

import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// The groups of services that run on the server.
class StackGroups extends StatelessWidget {
  const StackGroups({
    super.key,
    required this.groups,
    required this.busy,
    required this.isEnabled,
    required this.onAction,
    required this.onShowDocker,
    required this.host,
    required this.onOpen,
  });

  final List<StackGroup> groups;

  /// The one that is being changed.
  final String? busy;
  final bool isEnabled;
  final void Function(StackGroup group, GroupAction action) onAction;
  final VoidCallback onShowDocker;

  /// The address of the server.
  final String host;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) => InstallerCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Row(
              children: [
                const Expanded(
                    child: Text('On this server', style: installerTitle)),
                TextButton(
                  onPressed: onShowDocker,
                  child: const Text('Logs in Docker'),
                ),
              ],
            ),
            for (final group in groups) _group(group),
          ],
        ),
      );

  Widget _group(StackGroup group) {
    final running = group.members.where((m) => m.isRunning).length;
    final count = group.members.length;
    final canChange = isEnabled && busy == null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: filesBorder),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text.rich(TextSpan(children: [
            TextSpan(
                text: group.name,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            TextSpan(
              text: count == 0 ? '  no containers' : '  $running of $count run',
              style: TextStyle(
                  color: count > 0 && running == count
                      ? installerGreen
                      : filesRed),
            ),
          ])),
          for (final member in group.members)
            Row(
              spacing: 10,
              children: [
                Expanded(
                  child: Text(
                    '${member.service} ${member.version}'
                    '${member.port == null ? '' : ', port ${member.port}'}'
                    ' · ${member.status}',
                    style:
                        const TextStyle(color: installerMuted, fontSize: 13),
                  ),
                ),
                if (member.isRunning && member.port != null && member.isPublic)
                  OutlinedButton(
                    onPressed: () => onOpen(addressOf(member, host)!),
                    child: const Text('Open'),
                  ),
              ],
            ),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (running < count || count == 0)
                OutlinedButton(
                  onPressed: canChange
                      ? () => onAction(group, GroupAction.start)
                      : null,
                  child: const Text('Start'),
                ),
              if (running > 0)
                OutlinedButton(
                  onPressed: canChange
                      ? () => onAction(group, GroupAction.stop)
                      : null,
                  child: const Text('Stop'),
                ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: filesRed),
                onPressed: canChange
                    ? () => onAction(group, GroupAction.remove)
                    : null,
                child: const Text('Remove'),
              ),
              if (busy == group.name)
                const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
