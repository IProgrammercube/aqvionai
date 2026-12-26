import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/files/model/cron_job.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

/// Scheduled commands of the signed-in user.
class CronSection extends StatelessWidget {
  const CronSection({
    super.key,
    required this.jobs,
    required this.problem,
    required this.isEnabled,
    required this.onOpen,
    required this.onNew,
    required this.onDelete,
  });

  /// Null while loading or when there is a [problem].
  final List<CronJob>? jobs;
  final String? problem;
  final bool isEnabled;
  final ValueChanged<CronJob> onOpen;
  final VoidCallback onNew;
  final ValueChanged<CronJob> onDelete;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final jobs = this.jobs;
    return Container(
      decoration: filesCard,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 700;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 9, 16, 9),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text('Cron jobs',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    OutlinedButton(
                      onPressed: isEnabled && jobs != null ? onNew : null,
                      child: const Text('+ New job'),
                    ),
                  ],
                ),
              ),
              if (jobs == null || jobs.isEmpty)
                _line(Text(
                  problem ??
                      (jobs == null ? 'Loading...' : 'No cron jobs yet.'),
                  style: TextStyle(color: muted),
                )),
              for (final job in jobs ?? const <CronJob>[])
                _line(isWide ? _wide(job, muted) : _narrow(job, muted)),
            ],
          );
        },
      ),
    );
  }

  Widget _line(Widget child) => Container(
        decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        child: child,
      );

  Widget _wide(CronJob job, Color muted) => Row(
        spacing: 12,
        children: [
          SizedBox(width: 112, child: _schedule(job)),
          Expanded(child: _command(job)),
          Text(CronJob.describe(job.schedule) ?? '',
              style: TextStyle(color: muted)),
          ..._buttons(job),
        ],
      );

  Widget _narrow(CronJob job, Color muted) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          _command(job),
          Text(CronJob.describe(job.schedule) ?? job.schedule,
              style: TextStyle(color: muted)),
          Row(spacing: 8, children: _buttons(job)),
        ],
      );

  Widget _schedule(CronJob job) => Text(job.schedule, style: filesMono);

  Widget _command(CronJob job) => Text(job.command,
      maxLines: 2, overflow: TextOverflow.ellipsis);

  List<Widget> _buttons(CronJob job) => [
        OutlinedButton(
          onPressed: isEnabled ? () => onOpen(job) : null,
          child: const Text('View'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(foregroundColor: filesRed),
          onPressed: isEnabled ? () => onDelete(job) : null,
          child: const Text('Delete'),
        ),
      ];
}

/// Shows a job and lets the user change it, or adds a new one.
class CronJobDialog extends StatefulWidget {
  const CronJobDialog({super.key, this.job, required this.onSave});

  final CronJob? job;

  /// Throws an [SshException] if the server refuses the job.
  final Future<void> Function(String schedule, String command) onSave;

  @override
  State<CronJobDialog> createState() => _CronJobDialogState();
}

class _CronJobDialogState extends State<CronJobDialog> {
  static const _examples = {
    'Every 15 min': '*/15 * * * *',
    'Hourly': '0 * * * *',
    'Daily 02:00': '0 2 * * *',
    'Sundays 00:00': '0 0 * * 0',
  };

  final _form = GlobalKey<FormState>();
  late final _schedule =
      TextEditingController(text: widget.job?.schedule ?? '0 2 * * *');
  late final _command = TextEditingController(text: widget.job?.command);
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    _schedule.dispose();
    _command.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      await widget.onSave(
          _schedule.text.trim().split(RegExp(r'\s+')).join(' '),
          _command.text.trim());
      if (mounted) Navigator.pop(context);
    } on SshException catch (e) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _error = e.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final schedule = _schedule.text.trim().split(RegExp(r'\s+')).join(' ');
    return AlertDialog(
      title: Text(widget.job == null ? 'New cron job' : 'Cron job'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 14,
              children: [
                const SizedBox.shrink(),
                TextFormField(
                  controller: _schedule,
                  style: filesMono,
                  decoration: InputDecoration(
                    labelText: 'Schedule',
                    helperText: CronJob.describe(schedule) ??
                        'Minute, hour, day, month, weekday',
                  ),
                  validator: (_) => CronJob.isSchedule(schedule)
                      ? null
                      : 'Use five fields, such as 0 2 * * *',
                  onChanged: (_) => setState(() {}),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final MapEntry(:key, :value) in _examples.entries)
                      ActionChip(
                        label: Text(key),
                        onPressed: () => setState(() => _schedule.text = value),
                      ),
                  ],
                ),
                TextFormField(
                  controller: _command,
                  style: filesMono,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Command or script',
                    hintText: '/opt/app/backup.sh',
                  ),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Required' : null,
                ),
                const Text("Times use the server's time zone."),
                if (_error case final error?)
                  Text(error, style: const TextStyle(color: filesRed)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: Text(_isSaving ? 'Saving...' : 'Save'),
        ),
      ],
    );
  }
}
