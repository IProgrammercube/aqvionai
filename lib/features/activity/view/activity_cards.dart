import 'package:flutter/material.dart';

import 'package:aqvionai/features/activity/model/server_activity.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/activity/view/live_chart.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

/// Equal columns, as many as fit.
class CardGrid extends StatelessWidget {
  const CardGrid({super.key, required this.minWidth, required this.children});

  final double minWidth;
  final List<Widget> children;

  static const _gap = 16.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = ((constraints.maxWidth + _gap) / (minWidth + _gap))
            .floor()
            .clamp(1, children.length);
        // Avoids a last row with one card out of four.
        final even = columns == 3 && children.length == 4 ? 2 : columns;
        return Column(
          spacing: _gap,
          children: [
            for (var i = 0; i < children.length; i += even)
              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: _gap,
                  children: [
                    for (var j = i; j < i + even; j++)
                      Expanded(
                          child: j < children.length
                              ? children[j]
                              : const SizedBox.shrink()),
                  ],
                ),
              ),
          ],
        );
      },
    );
  }
}

/// A bar that shows how much is in use.
class UsageBar extends StatelessWidget {
  const UsageBar(
      {super.key, required this.value, required this.color, this.height = 7});

  /// 0 to 100.
  final double value;
  final Color color;
  final double height;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(end: value / 100),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOut,
        builder: (_, value, _) => LinearProgressIndicator(
          value: value,
          minHeight: height,
          borderRadius: BorderRadius.circular(height / 2),
          color: usageWarning(this.value)?.color ?? color,
          backgroundColor: activityLine,
        ),
      );
}

/// Says in words that something is nearly used up.
class UsageWarning extends StatelessWidget {
  const UsageWarning({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final warning = usageWarning(value);
    if (warning == null) return const SizedBox.shrink();
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 4,
      children: [
        Icon(Icons.warning_amber_rounded, size: 15, color: warning.color),
        Text(warning.label,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: warning.color)),
      ],
    );
  }
}

/// One headline value.
class StatCard extends StatelessWidget {
  const StatCard({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.details,
    this.usage,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String details;

  /// 0 to 100, for a value that has a limit.
  final double? usage;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: filesCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            spacing: 10,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 19, color: color),
              ),
              Expanded(
                child: Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: activityMuted)),
              ),
              if (usage case final usage?) UsageWarning(value: usage),
            ],
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 27,
                    fontWeight: FontWeight.w700,
                    fontFeatures: tabularFigures)),
          ),
          const SizedBox(height: 2),
          Text(details,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 13,
                  color: activityMuted,
                  fontFeatures: tabularFigures)),
          if (usage case final usage?) ...[
            const Spacer(),
            const SizedBox(height: 12),
            UsageBar(value: usage, color: color),
          ],
        ],
      ),
    );
  }
}

/// A titled card, with the names of the lines if there are several.
class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, required this.chart});

  final String title;
  final LiveChart chart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 10, 12),
      decoration: filesCard,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 14,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 16,
            runSpacing: 4,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
              if (chart.series.length > 1)
                Wrap(
                  spacing: 14,
                  children: [
                    for (final series in chart.series)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        spacing: 6,
                        children: [
                          SeriesKey(color: series.color),
                          Text(series.name,
                              style: const TextStyle(
                                  fontSize: 12.5, color: activityMuted)),
                        ],
                      ),
                  ],
                ),
            ],
          ),
          chart,
        ],
      ),
    );
  }
}

/// A row of name, bar and value.
class _UsageRow extends StatelessWidget {
  const _UsageRow({
    required this.name,
    required this.details,
    required this.value,
    required this.color,
  });

  final String name;
  final String details;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            spacing: 10,
            children: [
              Expanded(
                child: Text(name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
              ),
              UsageWarning(value: value),
              Text(details,
                  style: const TextStyle(
                      fontSize: 12.5,
                      color: activityMuted,
                      fontFeatures: tabularFigures)),
            ],
          ),
          UsageBar(value: value, color: color),
        ],
      );
}

class _ListCard extends StatelessWidget {
  const _ListCard({required this.title, required this.rows});

  final String title;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
        decoration: filesCard,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            ...rows,
          ],
        ),
      );
}

class CoresCard extends StatelessWidget {
  const CoresCard({super.key, required this.cores});

  final List<double> cores;

  @override
  Widget build(BuildContext context) => _ListCard(
        title: 'CPU cores',
        rows: [
          if (cores.isEmpty)
            const Text('Collecting data...',
                style: TextStyle(color: activityMuted)),
          for (final (i, core) in cores.indexed)
            _UsageRow(
              name: 'Core ${i + 1}',
              details: formatPercent(core),
              value: core,
              color: activityBlue,
            ),
        ],
      );
}

class DisksCard extends StatelessWidget {
  const DisksCard({super.key, required this.disks, required this.memory});

  final List<DiskUse> disks;
  final MemoryUse memory;

  @override
  Widget build(BuildContext context) => _ListCard(
        title: 'Disks and swap',
        rows: [
          for (final disk in disks)
            _UsageRow(
              name: disk.folder == '/' ? '/ (root)' : disk.folder,
              details: '${formatSize(disk.used)} of ${formatSize(disk.total)}',
              value: percent(disk.used, disk.used + disk.available),
              color: activityOrange,
            ),
          if (memory.swapTotal == 0)
            const Text('No swap memory is set up.',
                style: TextStyle(fontSize: 13, color: activityMuted))
          else
            _UsageRow(
              name: 'Swap',
              details:
                  '${formatSize(memory.swapUsed)} of ${formatSize(memory.swapTotal)}',
              value: percent(memory.swapUsed, memory.swapTotal),
              color: activityGreen,
            ),
        ],
      );
}
