import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/browser.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view/registry_login.dart';
import 'package:aqvionai/features/docker/view_model/docker_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/command_view.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;

/// The steps of a deployment and what the server says.
class DeployProgress extends ConsumerWidget {
  const DeployProgress(
      {super.key,
      required this.job,
      required this.isConnected,
      required this.onClose,
      required this.onLogin});

  final DeployJob job;
  final bool isConnected;
  final VoidCallback onClose;

  /// Goes on with another login. Returns whether it has started.
  final Future<bool> Function(LoginChoice choice) onLogin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (:name, :isUpdate, :steps) = job.plan;
    final isRunning = job.outcome == JobOutcome.running;
    final title = switch (job.outcome) {
      JobOutcome.running => isUpdate ? 'Updating $name' : 'Deploying $name',
      JobOutcome.succeeded => isUpdate ? '$name is updated' : '$name runs',
      JobOutcome.failed =>
        isUpdate ? '$name was not updated' : '$name was not deployed',
    };
    final address = job.result?.text;
    final canOpen = address != null &&
        address.startsWith('http') &&
        !address.contains('127.0.0.1');
    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: installerTitle)),
              if (!isRunning)
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  tooltip: 'Close',
                  onPressed: onClose,
                ),
            ],
          ),
          JobStepsWithCommands(
            steps: steps,
            step: job.step,
            outcome: job.outcome,
            commands: job.commands,
          ),
          if (job.message case final message?)
            _box(
              const Color(0xFFFEF2F2),
              SelectableText(message,
                  style: const TextStyle(color: filesRed, height: 1.4)),
            ),
          if (job.loginRequest case final request?)
            LoginRequestForm(
                request: request, isEnabled: isConnected, onContinue: onLogin),
          if (job.loginNote case final note?)
            Text(note, style: const TextStyle(color: installerMuted)),
          if (job.result case (:final title, :final text))
            _box(
              const Color(0xFFF0FDF4),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 8,
                children: [
                  PathLine(title: title, path: text),
                  if (canOpen) ...[
                    const Text(
                      'If it does not open, allow this port in your cloud '
                      'too. At AWS, that is the security group of the server.',
                      style: TextStyle(color: installerMuted, fontSize: 13),
                    ),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.open_in_new_rounded, size: 17),
                      label: const Text('Open'),
                      onPressed: () async {
                        final opened =
                            await ref.read(openInBrowserProvider)(address);
                        if (!opened && context.mounted) {
                          showErrorMessage(
                              context, 'The browser could not be opened.');
                        }
                      },
                    ),
                  ],
                ],
              ),
            ),
          if (isRunning)
            Text(
              isConnected
                  ? 'This runs on the server, so you can use other screens '
                      'meanwhile.'
                  : 'Reconnect to see how it went.',
              style: const TextStyle(color: installerMuted, fontSize: 13),
            ),
          ServerOutput(lines: job.lines),
        ],
      ),
    );
  }

  Widget _box(Color color, Widget child) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
        child: child,
      );
}
