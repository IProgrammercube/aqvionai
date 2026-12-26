import 'package:flutter/material.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';

/// Chart colours that stay distinct for colour-blind readers. Orange and green
/// are too light for text, so names are always written in the text colour.
const activityBlue = Color(0xFF257DE0);
const activityOrange = Color(0xFFF47230);
const activityGreen = Color(0xFF00B894);

const activityLine = Color(0xFFE2E8F0);
const activityMuted = Color(0xFF475569);
const _warning = Color(0xFFB45309);

/// Digits of equal width, so changing values don't jump.
const tabularFigures = [FontFeature.tabularFigures()];

/// How worrying a share in use is. Null when it is fine.
({String label, Color color})? usageWarning(double percent) => percent >= 90
    ? (label: 'Very high', color: filesRed)
    : percent >= 75
        ? (label: 'High', color: _warning)
        : null;

String formatPercent(double? value) => value == null
    ? '–'
    : '${value.toStringAsFixed(value > 0 && value < 9.95 ? 1 : 0)}%';

String formatSpeed(double? bytes) =>
    bytes == null ? '–' : '${formatSize(bytes.round())}/s';

/// Such as "3 days 4 h" or "12 min".
String formatUptime(Duration time) {
  final (days, hours, minutes) =
      (time.inDays, time.inHours % 24, time.inMinutes % 60);
  if (days > 0) return '$days ${days == 1 ? 'day' : 'days'} $hours h';
  return hours > 0 ? '$hours h $minutes min' : '$minutes min';
}
