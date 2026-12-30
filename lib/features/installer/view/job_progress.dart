import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart';

/// The steps of a job and what the server says.
class JobProgress extends StatelessWidget {
  const JobProgress(
      {super.key,
      required this.job,
      required this.isConnected,
      required this.host});

  final InstallJob job;

  /// Address of the server.
  final String host;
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
          JobKind.configure => 'Configuring $label',
          JobKind.password => 'Updating the $label password',
          _ => 'Installing $label',
        },
      JobOutcome.succeeded => switch (kind) {
          JobKind.cleanUp => 'Space was freed up',
          JobKind.uninstall => '$label was uninstalled',
          JobKind.configure => '$label is configured',
          JobKind.password => 'The $label password is updated',
          _ => '$label is installed',
        },
      JobOutcome.failed => switch (kind) {
          JobKind.cleanUp => 'Freeing up space did not work',
          JobKind.uninstall => '$label was not uninstalled',
          JobKind.configure => 'Configuring $label did not work',
          JobKind.password => 'Updating the $label password did not work',
          _ => 'Installing $label did not work',
        },
    };
    final showsJenkins = job.plan.package == ServerPackage.jenkins &&
        kind == JobKind.install &&
        job.outcome == JobOutcome.succeeded;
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
            JobStepRow(number: i + 1, title: step, status: JobStepStatus.of(i, job.step, job.outcome)),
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
          if (job.results.isNotEmpty || showsJenkins)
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
                  if (showsJenkins)
                    PathLine(
                      title: 'Open Jenkins in your browser',
                      path:
                          '${Uri(scheme: 'http', host: host, port: jenkinsPort)}',
                    ),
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
          ServerOutput(lines: job.lines),
        ],
      ),
    );
  }
}

enum JobStepStatus {
  done('Done'),
  running('Running'),
  waiting('Waiting'),
  failed('Failed'),
  skipped('Not run');

  const JobStepStatus(this.label);

  /// Of step [index] in a job that has come to step [current].
  factory JobStepStatus.of(int index, int current, JobOutcome outcome) =>
      index < current
          ? done
          : index > current
              ? (outcome == JobOutcome.failed ? skipped : waiting)
              : outcome == JobOutcome.failed
                  ? failed
                  : running;

  final String label;
}

class JobStepRow extends StatelessWidget {
  const JobStepRow(
      {super.key,
      required this.number, required this.title, required this.status});

  final int number;
  final String title;
  final JobStepStatus status;

  @override
  Widget build(BuildContext context) {
    final isActive =
        status == JobStepStatus.running || status == JobStepStatus.failed;
    return Row(
      spacing: 12,
      children: [
        CircleAvatar(
          radius: 14,
          backgroundColor: switch (status) {
            JobStepStatus.done => installerGreen,
            JobStepStatus.running => filesBlue,
            JobStepStatus.failed => filesRed,
            _ => const Color(0xFF64748B),
          },
          child: switch (status) {
            JobStepStatus.done =>
              const Icon(Icons.check_rounded, size: 17, color: Colors.white),
            JobStepStatus.failed =>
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
class ServerOutput extends StatefulWidget {
  const ServerOutput({
    super.key,
    required this.lines,
    this.height = 260,
    this.emptyText = 'Waiting for the server...',
  });

  final List<String> lines;

  /// Null to fill the room.
  final double? height;
  final String emptyText;

  @override
  State<ServerOutput> createState() => _ServerOutputState();
}

class _ServerOutputState extends State<ServerOutput> {
  final _scroll = ScrollController();

  /// What is shown while the user reads older lines, so that new ones don't
  /// push them away. Null while the newest are shown.
  List<String>? _held;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final isAtNewest = _scroll.offset < 30;
      if (isAtNewest == (_held == null)) return;
      setState(() => _held = isAtNewest ? null : widget.lines);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lines = _held ?? widget.lines;
    return Stack(
      children: [
        Container(
          height: widget.height,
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
                    ? widget.emptyText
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
