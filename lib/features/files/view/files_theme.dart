import 'package:flutter/material.dart';

import 'package:aqvionai/features/servers/view/servers_theme.dart';

const filesBlue = Color(0xFF1D4ED8);
const filesRed = Color(0xFFB91C1C);
const filesFolder = Color(0xFFF59E0B);
const filesDocument = Color(0xFF64748B);
const filesBorder = Color(0xFFCBD5E1);

final filesTheme = serversTheme.copyWith(
  scaffoldBackgroundColor: const Color(0xFFF1F5F9),
  dialogTheme: const DialogThemeData(backgroundColor: Colors.white),
  colorScheme: serversTheme.colorScheme.copyWith(
    primary: filesBlue,
    error: filesRed,
    onSurfaceVariant: const Color(0xFF475569),
    surfaceContainerHighest: const Color(0xFFDBEAFE),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: filesBlue,
      backgroundColor: Colors.white,
      side: const BorderSide(color: filesBorder),
      padding: const EdgeInsets.symmetric(horizontal: 13),
      minimumSize: const Size(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: filesBlue,
      foregroundColor: Colors.white,
      minimumSize: const Size(0, 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
    ),
  ),
);

/// Fixed-width text for file contents and cron schedules.
const filesMono = TextStyle(
  fontFamily: 'Menlo',
  fontFamilyFallback: ['Consolas', 'Roboto Mono', 'monospace', 'Courier New'],
  fontSize: 13.5,
  height: 1.5,
);

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

/// Such as "24 Dec", with the year if it is not the current one.
String formatDate(DateTime? date) {
  if (date == null) return '–';
  final day = '${date.day} ${_months[date.month - 1]}';
  return date.year == DateTime.now().year ? day : '$day ${date.year}';
}

/// Such as "220 KB" or "1.2 GB".
String formatSize(int bytes) {
  if (bytes < 1024) return '$bytes B';
  var value = bytes / 1024;
  var unit = 0;
  const units = ['KB', 'MB', 'GB', 'TB', 'PB'];
  // 1023.95 would otherwise be rounded to 1024.0.
  while (value >= 1023.95 && unit < units.length - 1) {
    value /= 1024;
    unit++;
  }
  final digits = value < 10 && unit > 0 ? 1 : 0;
  final text = value.toStringAsFixed(digits);
  return '${text.endsWith('.0') ? text.substring(0, text.length - 2) : text} ${units[unit]}';
}
