import 'dart:math';

import 'package:flutter/material.dart';

import 'package:aqvionai/features/activity/view/activity_theme.dart';

class ChartSeries {
  const ChartSeries(this.name, this.color, this.values);

  final String name;
  final Color color;

  /// One for each time of the chart.
  final List<double> values;
}

/// Lines that grow to the right as time passes. Pointing at the chart, or
/// touching it, shows the values of that moment.
class LiveChart extends StatefulWidget {
  const LiveChart({
    super.key,
    required this.times,
    required this.series,
    required this.format,
    this.maximum,
    this.height = 170,
  });

  final List<DateTime> times;
  final List<ChartSeries> series;
  final String Function(double value) format;

  /// Top of the scale. Without one, it follows the values, as bytes.
  final double? maximum;
  final double height;

  @override
  State<LiveChart> createState() => _LiveChartState();
}

class _LiveChartState extends State<LiveChart> {
  static const _axisWidth = 64.0;
  static const _timeHeight = 20.0;

  /// Where the user points, from the left of the plot.
  double? _pointer;

  /// The next round number of bytes, such as 200 KB.
  static double _roundMaximum(double value) {
    var unit = 1024.0;
    while (value > 500 * unit) {
      unit *= 1024;
    }
    return const [1, 2, 5, 10, 20, 50, 100, 200, 500, 1024]
            .firstWhere((step) => step * unit >= value) *
        unit;
  }

  static String _clock(DateTime time) =>
      [time.hour, time.minute, time.second]
          .map((part) => '$part'.padLeft(2, '0'))
          .join(':');

  @override
  Widget build(BuildContext context) {
    final times = widget.times;
    if (times.isEmpty) {
      return SizedBox(
        height: widget.height,
        child: const Center(
          child: Text('Collecting data...',
              style: TextStyle(color: activityMuted)),
        ),
      );
    }
    final maximum = widget.maximum ??
        _roundMaximum([for (final s in widget.series) ...s.values].reduce(max));
    // Starts with one minute, so a new chart is not almost empty.
    final span = max(60000, times.last.difference(times.first).inMilliseconds);
    // 1 for now, 0 for the left edge.
    final positions = [
      for (final time in times)
        1 - times.last.difference(time).inMilliseconds / span,
    ];

    return Semantics(
      label: [
        for (final s in widget.series)
          '${s.name}: ${widget.format(s.values.last)}',
      ].join(', '),
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth - _axisWidth;
            final height = widget.height - _timeHeight;
            final selected = _pointer == null
                ? null
                : _nearest(positions, _pointer! / width);
            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  width: width,
                  height: height,
                  child: MouseRegion(
                    onHover: (event) =>
                        setState(() => _pointer = event.localPosition.dx),
                    onExit: (_) => setState(() => _pointer = null),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapDown: (details) =>
                          setState(() => _pointer = details.localPosition.dx),
                      onHorizontalDragUpdate: (details) =>
                          setState(() => _pointer = details.localPosition.dx),
                      onHorizontalDragEnd: (_) =>
                          setState(() => _pointer = null),
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _ChartPainter(
                            times: times,
                            positions: positions,
                            series: widget.series,
                            maximum: maximum,
                            selected: selected,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                for (final part in const [1.0, 0.5, 0.0])
                  Positioned(
                    left: width + 8,
                    top: (height - 1) * (1 - part) -
                        (part == 1 ? 0 : (part == 0 ? 14 : 7)),
                    child: _axisText(widget.format(maximum * part)),
                  ),
                Positioned(
                  left: 0,
                  bottom: 0,
                  child: _axisText(span < 90000
                      ? '${(span / 1000).round()} s ago'
                      : '${(span / 60000).round()} min ago'),
                ),
                Positioned(
                    left: width - 24, bottom: 0, child: _axisText('Now')),
                if (selected != null)
                  _tooltip(selected, positions[selected] * width, width),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _axisText(String text) => Text(text,
      style: const TextStyle(
          fontSize: 11, color: activityMuted, fontFeatures: tabularFigures));

  static int _nearest(List<double> positions, double pointer) {
    var nearest = 0;
    for (var i = 1; i < positions.length; i++) {
      if ((positions[i] - pointer).abs() <
          (positions[nearest] - pointer).abs()) {
        nearest = i;
      }
    }
    return nearest;
  }

  Widget _tooltip(int index, double x, double width) {
    // On the side with more room, so it doesn't cover the moment itself.
    final isLeft = x > width / 2;
    return Positioned(
      left: isLeft ? null : x + 12,
      right: isLeft ? _axisWidth + width - x + 12 : null,
      top: 4,
      child: IgnorePointer(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: activityLine),
            boxShadow: const [
              BoxShadow(
                  color: Color(0x1F0F172A), blurRadius: 10, offset: Offset(0, 3))
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 3,
            children: [
              _axisText(_clock(widget.times[index])),
              for (final s in widget.series)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 6,
                  children: [
                    SeriesKey(color: s.color),
                    Text('${s.name}  ${widget.format(s.values[index])}',
                        style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            fontFeatures: tabularFigures)),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A short piece of a line, to say which one is meant.
class SeriesKey extends StatelessWidget {
  const SeriesKey({super.key, required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 12,
        height: 3,
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(2)),
      );
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.times,
    required this.positions,
    required this.series,
    required this.maximum,
    required this.selected,
  });

  /// A longer time without values, such as a pause, is left open.
  static const _longestGap = Duration(seconds: 25);

  final List<DateTime> times;
  final List<double> positions;
  final List<ChartSeries> series;
  final double maximum;
  final int? selected;

  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = activityLine
      ..strokeWidth = 1;
    for (final part in const [0.0, 0.25, 0.5, 0.75, 1.0]) {
      final y = 0.5 + (size.height - 1) * part;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    if (selected case final index?) {
      final x = positions[index] * size.width;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height),
          Paint()..color = const Color(0xFF94A3B8));
    }

    for (final s in series) {
      Offset at(int i) => Offset(
            positions[i] * size.width,
            size.height -
                1 -
                (size.height - 2) * (s.values[i] / maximum).clamp(0, 1),
          );
      final line = Path();
      final area = Path();
      var start = 0;
      void closeArea(int end) => area
        ..lineTo(at(end).dx, size.height)
        ..lineTo(at(start).dx, size.height)
        ..close();
      for (var i = 0; i < times.length; i++) {
        final point = at(i);
        if (i == 0 || times[i].difference(times[i - 1]) > _longestGap) {
          if (i > 0) closeArea(i - 1);
          start = i;
          line.moveTo(point.dx, point.dy);
          area.moveTo(point.dx, point.dy);
        } else {
          line.lineTo(point.dx, point.dy);
          area.lineTo(point.dx, point.dy);
        }
      }
      closeArea(times.length - 1);
      canvas.drawPath(area, Paint()..color = s.color.withValues(alpha: 0.1));
      canvas.drawPath(
          line,
          Paint()
            ..color = s.color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round);
      final end = at(selected ?? times.length - 1);
      canvas.drawCircle(end, 6, Paint()..color = Colors.white);
      canvas.drawCircle(end, 4, Paint()..color = s.color);
    }
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.times != times || old.selected != selected;
}
