import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;

/// The steps of a job and, next to them, the commands that do them. If there is
/// little room, the commands are below the steps.
class JobStepsWithCommands extends StatelessWidget {
  const JobStepsWithCommands({
    super.key,
    required this.steps,
    required this.step,
    required this.outcome,
    required this.commands,
  });

  final List<String> steps;

  /// Index of the step that runs, or that failed.
  final int step;
  final JobOutcome outcome;
  final List<JobCommand> commands;

  @override
  Widget build(BuildContext context) {
    final rows = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        for (final (i, title) in steps.indexed)
          JobStepRow(
            number: i + 1,
            title: title,
            status: JobStepStatus.of(i, step, outcome),
          ),
      ],
    );
    if (commands.isEmpty) return rows;
    final view = CommandView(
        steps: steps, step: step, outcome: outcome, commands: commands);
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 620
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [rows, view],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 18,
              children: [
                Expanded(flex: 2, child: rows),
                Expanded(flex: 3, child: view),
              ],
            ),
    );
  }
}

/// Shows the commands of a job, each with what it does. Only for reading.
class CommandView extends StatefulWidget {
  const CommandView({
    super.key,
    required this.steps,
    required this.step,
    required this.outcome,
    required this.commands,
    this.title = 'Commands on the server',
  });

  final String title;
  final List<String> steps;
  final int step;
  final JobOutcome outcome;
  final List<JobCommand> commands;

  @override
  State<CommandView> createState() => _CommandViewState();
}

class _CommandViewState extends State<CommandView> {
  static const _muted = Color(0xFF94A3B8);

  final _scroll = ScrollController();
  final _current = GlobalKey();

  @override
  void initState() {
    super.initState();
    _showCurrent();
  }

  @override
  void didUpdateWidget(CommandView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.step != widget.step) _showCurrent();
  }

  /// Scrolls only this list, never the page around it.
  void _showCurrent() => WidgetsBinding.instance.addPostFrameCallback((_) {
        final box = _current.currentContext?.findRenderObject();
        if (!mounted || box == null || !_scroll.hasClients) return;
        _scroll.position.ensureVisible(box,
            duration: const Duration(milliseconds: 250));
      });

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxHeight: 360),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(widget.title,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w700)),
                  ),
                  const Icon(Icons.visibility_outlined, size: 15, color: _muted),
                  const SizedBox(width: 5),
                  const Text('View only',
                      style: TextStyle(color: _muted, fontSize: 12)),
                ],
              ),
            ),
            const Divider(height: 1, color: Color(0xFF334155)),
            Flexible(
              child: SelectionArea(
                child: SingleChildScrollView(
                  controller: _scroll,
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final (i, title) in widget.steps.indexed)
                        if (widget.commands.any((c) => c.step == i))
                          _step(i, title),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(14, 8, 14, 12),
                        child: Text(
                          'These are the main commands. Checks around them are '
                          'left out, and passwords and tokens are never shown.',
                          style: TextStyle(
                              color: _muted, fontSize: 12, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );

  Widget _step(int index, String title) {
    final isCurrent = index == widget.step;
    final (color, state) = switch (
        JobStepStatus.of(index, widget.step, widget.outcome)) {
      JobStepStatus.done => (const Color(0xFF4ADE80), 'done'),
      JobStepStatus.running => (const Color(0xFF60A5FA), 'running'),
      JobStepStatus.failed => (const Color(0xFFF87171), 'failed'),
      JobStepStatus.waiting => (_muted, 'waiting'),
      JobStepStatus.skipped => (_muted, 'not run'),
    };
    return Container(
      key: isCurrent ? _current : null,
      padding: const EdgeInsets.fromLTRB(11, 10, 14, 10),
      decoration: BoxDecoration(
        color: isCurrent ? const Color(0xFF1E293B) : null,
        border: Border(
            left: BorderSide(
                color: isCurrent ? color : Colors.transparent, width: 3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Text('${index + 1}. $title · $state',
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
          for (final JobCommand(:step, :command, :about) in widget.commands)
            if (step == index)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text('\$ $command',
                      style: filesMono.copyWith(
                          color: const Color(0xFFE2E8F0), fontSize: 12.5)),
                  Text(about,
                      style: const TextStyle(
                          color: _muted, fontSize: 12.5, height: 1.4)),
                ],
              ),
        ],
      ),
    );
  }
}
