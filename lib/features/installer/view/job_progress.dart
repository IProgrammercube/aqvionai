import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart';

/// The steps of a job and what the server says.
class JobProgress extends StatelessWidget {
  const JobProgress({super.key, required this.job, required this.isConnected});

  final InstallJob job;
  final bool isConnected;

  @override
  Widget build(BuildContext context) {
    final label = job.plan.package?.label ?? '';
    final kind = job.plan.kind;
    final color = switch (job.outcome) {
      JobOutcome.running => filesBlue,
      JobOutcome.succeeded => installerGreen,
      JobOutcome.failed => filesRed,
    };
    final title = switch (job.outcome) {
      JobOutcome.running => switch (kind) {
          JobKind.cleanUp => 'Freeing up space',
          JobKind.uninstall => 'Uninstalling $label',
          _ => 'Installing $label',
        },
      JobOutcome.succeeded => switch (kind) {
          JobKind.cleanUp => 'Space was freed up',
          JobKind.uninstall => '$label was uninstalled',
          _ => '$label is installed',
        },
      JobOutcome.failed => switch (kind) {
          JobKind.cleanUp => 'Freeing up space did not work',
          JobKind.uninstall => '$label was not uninstalled',
          _ => 'Installing $label did not work',
        },
    };
    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 14,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: installerTitle)),
              Text('${(job.progress * 100).round()}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.w700)),
            ],
          ),
          LinearProgressIndicator(
            value: job.progress,
            minHeight: 7,
            color: color,
            backgroundColor: const Color(0xFFE2E8F0),
            borderRadius: BorderRadius.circular(4),
          ),
          for (final (i, step) in job.plan.steps.indexed)
            _Step(number: i + 1, title: step, status: _status(i)),
          if (job.message case final message?)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(9),
              ),
              child: SelectableText(message,
                  style: const TextStyle(color: filesRed, height: 1.4)),
            ),
          if (job.results.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF0FDF4),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  for (final (:title, :text) in job.results)
                    PathLine(title: title, path: text),
                  if (job.plan.package == ServerPackage.java)
                    const Text(
                      'Terminals that are already open need a new tab to use '
                      'it.',
                      style: TextStyle(color: installerMuted, fontSize: 13),
                    ),
                ],
              ),
            ),
          if (job.isRunning)
            Text(
              isConnected
                  ? 'This runs on the server, so you can use other screens '
                      'meanwhile.'
                  : 'Reconnect to see how it went.',
              style: const TextStyle(color: installerMuted, fontSize: 13),
            ),
          _Output(lines: job.lines),
        ],
      ),
    );
  }

  _StepStatus _status(int index) => index < job.step
      ? _StepStatus.done
      : index > job.step
          ? (job.outcome == JobOutcome.failed
              ? _StepStatus.skipped
              : _StepStatus.waiting)
          : job.outcome == JobOutcome.failed
              ? _StepStatus.failed
              : _StepStatus.running;
}

enum _StepStatus {
  done('Done'),
  running('Running'),
  waiting('Waiting'),
  failed('Failed'),
  skipped('Not run');

  const _StepStatus(this.label);

  final String label;
}

class _Step extends StatelessWidget {
  const _Step(
      {required this.number, required this.title, required this.status});

  final int number;
  final String title;
  final _StepStatus status;

  @override
  Widget build(BuildContext context) {
    final isActive =
        status == _StepStatus.running || status == _StepStatus.failed;
    return Row(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: switch (status) {
            _StepStatus.done => installerGreen,
            _StepStatus.running => filesBlue,
            _StepStatus.failed => filesRed,
            _ => const Color(0xFF64748B),
          },
          child: switch (status) {
            _StepStatus.done =>
              const Icon(Icons.check_rounded, size: 17, color: Colors.white),
            _StepStatus.failed =>
              const Icon(Icons.close_rounded, size: 17, color: Colors.white),
            _ => Text('$number',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
          },
        ),
        Expanded(
          child: Text(title,
              style: TextStyle(
                  fontWeight: isActive ? FontWeight.w700 : FontWeight.w400)),
        ),
        Text(status.label, style: const TextStyle(color: installerMuted)),
      ],
    );
  }
}

/// Shows the newest lines, unless the user has scrolled up.
class _Output extends StatefulWidget {
  const _Output({required this.lines});

  final List<String> lines;

  @override
  State<_Output> createState() => _OutputState();
}

class _OutputState extends State<_Output> {
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = widget.lines;
    return Stack(
      children: [
        Container(
          height: 260,
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF0F172A),
            borderRadius: BorderRadius.circular(10),
          ),
          child: SelectionArea(
            // Reversed, so that it stays at the newest line by itself.
            child: ListView.builder(
              controller: _scroll,
              reverse: true,
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              itemCount: lines.isEmpty ? 1 : lines.length,
              itemBuilder: (_, i) => Text(
                lines.isEmpty
                    ? 'Waiting for the server...'
                    : lines[lines.length - 1 - i],
                style: filesMono.copyWith(
                    color: const Color(0xFFE2E8F0), fontSize: 12.5),
              ),
            ),
          ),
        ),
        if (lines.isNotEmpty)
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(Icons.copy_rounded, size: 17),
              color: const Color(0xFFCBD5E1),
              tooltip: 'Copy output',
              onPressed: () {
                Clipboard.setData(ClipboardData(text: lines.join('\n')));
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Output copied')));
              },
            ),
          ),
      ],
    );
  }
}
