import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/activity/model/server_activity.dart';
import 'package:aqvionai/features/activity/view/activity_cards.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/activity/view/live_chart.dart';
import 'package:aqvionai/features/activity/view/process_table.dart';
import 'package:aqvionai/features/activity/view_model/activity_view_model.dart';
import 'package:aqvionai/features/files/view/file_dialogs.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';

/// What one server is doing.
class ActivityTab extends ConsumerStatefulWidget {
  const ActivityTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<ActivityTab> createState() => _ActivityTabState();
}

class _ActivityTabState extends ConsumerState<ActivityTab> {
  late final _provider = activityViewModelProvider(widget.tabId);

  ActivityViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.start(widget.server);
    });
  }

  Future<bool> _confirm(Widget dialog) async =>
      await showDialog<bool>(
        context: context,
        builder: (_) => Theme(data: filesTheme, child: dialog),
      ) ??
      false;

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    if (await _confirm(ChangedIdentityDialog(
            host: widget.server.host, fingerprint: fingerprint)) &&
        mounted) {
      await _viewModel.connect(trustedFingerprint: fingerprint);
    }
  }

  Future<void> _stop(ServerProcess process, {required bool force}) async {
    final confirmed = await _confirm(DeleteDialog(
      title: '${force ? 'Force stop' : 'Stop'} ${process.name}?',
      details: '${process.command}\n\n${force ? 'It ends at once and can\'t save its work.' : 'It is asked to finish and close. If it ignores this, use Force stop.'}',
      action: force ? 'Force stop' : 'Stop',
    ));
    if (!confirmed || !mounted) return;
    try {
      await _viewModel.stopProcess(process, force: force);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(force
              ? '${process.name} was stopped.'
              : '${process.name} was asked to stop.')));
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.changedFingerprint),
        (_, fingerprint) {
      if (fingerprint != null) _askAboutChangedIdentity(fingerprint);
    });
    if (state.login.isEmpty) {
      return ServerConnectingView(
        serverName: widget.server.name,
        status: state.status,
        notice: state.notice,
        needsKey: state.needsKey,
        onChooseKey: _viewModel.pickKeyFile,
        onConnect: _viewModel.connect,
      );
    }

    final activity = state.activity;
    final isConnected = state.status == ConnectionStatus.connected;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        if (!isConnected) ...[_offline(state), const SizedBox(height: 16)],
        if (state.problem case final problem?) ...[
          ConnectionNoticeBar(notice: (text: problem, isError: true)),
          const SizedBox(height: 16),
        ],
        _heading(state, isConnected),
        const SizedBox(height: 16),
        if (activity != null)
          ..._sections(state, activity, isConnected)
        else if (isConnected && state.problem == null)
          const Padding(
            padding: EdgeInsets.all(48),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
    );
  }

  Widget _offline(ActivityState state) {
    final isConnecting = state.status == ConnectionStatus.connecting;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: state.notice == null
              ? const SizedBox.shrink()
              : ConnectionNoticeBar(notice: state.notice!),
        ),
        FilledButton(
          onPressed: isConnecting ? null : _viewModel.connect,
          child: Text(isConnecting ? 'Connecting...' : 'Reconnect'),
        ),
      ],
    );
  }

  Widget _heading(ActivityState state, bool isConnected) {
    final activity = state.activity;
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.server.name,
                style:
                    const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
            Text(
              [
                if (activity == null)
                  state.login
                else ...[
                  activity.system,
                  'running for ${formatUptime(activity.uptime)}',
                  if (activity.users > 0)
                    '${activity.users} logged in to a terminal',
                ],
              ].join(' · '),
              style: const TextStyle(color: activityMuted),
            ),
          ],
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 10,
          children: [
            PopupMenuButton<Duration>(
              enabled: isConnected,
              tooltip: 'How often to update',
              color: Colors.white,
              initialValue: state.interval,
              onSelected: _viewModel.setInterval,
              itemBuilder: (_) => [
                for (final seconds in const [2, 5, 10])
                  PopupMenuItem(
                    value: Duration(seconds: seconds),
                    child: Text('Every $seconds seconds'),
                  ),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.isPaused
                        ? 'Paused'
                        : 'Every ${state.interval.inSeconds} seconds'),
                    const Icon(Icons.arrow_drop_down_rounded),
                  ],
                ),
              ),
            ),
            OutlinedButton.icon(
              icon: Icon(
                  state.isPaused
                      ? Icons.play_arrow_rounded
                      : Icons.pause_rounded,
                  size: 19),
              label: Text(state.isPaused ? 'Resume' : 'Pause'),
              onPressed: isConnected ? _viewModel.togglePause : null,
            ),
          ],
        ),
      ],
    );
  }

  List<Widget> _sections(
      ActivityState state, ServerActivity activity, bool isConnected) {
    final memory = activity.memory;
    double usage(DiskUse disk) => percent(disk.used, disk.used + disk.available);
    final fullest = activity.disks.isEmpty
        ? null
        : activity.disks.reduce((a, b) => usage(b) > usage(a) ? b : a);
    final times = [for (final point in state.history) point.time];
    List<double> values(double Function(ActivityPoint point) value) =>
        [for (final point in state.history) value(point)];

    return [
      CardGrid(
        minWidth: 210,
        children: [
          StatCard(
            icon: Icons.memory_rounded,
            color: activityBlue,
            title: 'CPU',
            value: formatPercent(activity.cpu),
            details: 'Load ${activity.load.map((l) => l.toStringAsFixed(2)).join('  ')}',
            usage: activity.cpu ?? 0,
          ),
          StatCard(
            icon: Icons.developer_board_rounded,
            color: activityGreen,
            title: 'Memory',
            value: formatPercent(percent(memory.used, memory.total)),
            details:
                '${formatSize(memory.used)} of ${formatSize(memory.total)}',
            usage: percent(memory.used, memory.total),
          ),
          StatCard(
            icon: Icons.storage_rounded,
            color: activityOrange,
            title: 'Disk',
            value: fullest == null ? '–' : formatPercent(usage(fullest)),
            details: fullest == null
                ? 'Unknown'
                : '${formatSize(fullest.available)} free on ${fullest.folder}',
            usage: fullest == null ? 0 : usage(fullest),
          ),
          StatCard(
            icon: Icons.swap_vert_rounded,
            color: activityBlue,
            title: 'Network',
            value: '↓ ${formatSpeed(activity.network?.incoming)}',
            details: '↑ ${formatSpeed(activity.network?.outgoing)} sent',
          ),
        ],
      ),
      const SizedBox(height: 16),
      CardGrid(
        minWidth: 420,
        children: [
          ChartCard(
            title: 'CPU use',
            chart: LiveChart(
              times: times,
              maximum: 100,
              format: formatPercent,
              series: [
                ChartSeries('CPU', activityBlue, values((p) => p.cpu)),
              ],
            ),
          ),
          ChartCard(
            title: 'Memory use',
            chart: LiveChart(
              times: times,
              maximum: 100,
              format: formatPercent,
              series: [
                ChartSeries('Memory', activityGreen, values((p) => p.memory)),
              ],
            ),
          ),
          ChartCard(
            title: 'Network',
            chart: LiveChart(
              times: times,
              format: formatSpeed,
              series: [
                ChartSeries('Received', activityBlue,
                    values((p) => p.network.incoming)),
                ChartSeries('Sent', activityOrange,
                    values((p) => p.network.outgoing)),
              ],
            ),
          ),
          ChartCard(
            title: 'Disk activity',
            chart: LiveChart(
              times: times,
              format: formatSpeed,
              series: [
                ChartSeries(
                    'Read', activityBlue, values((p) => p.disk.incoming)),
                ChartSeries(
                    'Written', activityOrange, values((p) => p.disk.outgoing)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 16),
      CardGrid(
        minWidth: 420,
        children: [
          CoresCard(cores: activity.cores),
          DisksCard(disks: activity.disks, memory: memory),
        ],
      ),
      const SizedBox(height: 16),
      ProcessTable(
        processes: activity.processes,
        totalMemory: memory.total,
        isEnabled: isConnected,
        onStop: _stop,
      ),
    ];
  }
}
