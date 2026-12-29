import 'dart:convert';

import 'package:aqvionai/core/ssh/server_text.dart';
import 'package:aqvionai/features/services/model/server_service.dart';

final _error = RegExp(
    r'\b(errors?|fail(ed|ure|s)?|fatal|panic|emerg|crit(ical)?|alert|'
    r'exception)\b',
    caseSensitive: false);
final _warning = RegExp(r'\bwarn(ing)?s?\b', caseSensitive: false);

/// Many programs give their errors no level, so the text counts too.
LogLevel _level(String text, [int? priority]) {
  if (priority != null && priority <= 3 || _error.hasMatch(text)) {
    return LogLevel.error;
  }
  return priority == 4 || _warning.hasMatch(text)
      ? LogLevel.warning
      : LogLevel.normal;
}

/// From `journalctl -o json`. Null if it is not an entry.
LogLine? parseJournalLine(String line) {
  final Object? entry;
  try {
    entry = jsonDecode(line);
  } on FormatException {
    return null;
  }
  if (entry is! Map<String, dynamic>) return null;
  final message = switch (entry['MESSAGE']) {
    final String text => text,
    // Text with control codes comes as a list of bytes.
    final List<dynamic> bytes when bytes.every((b) => b is int) =>
      utf8.decode(bytes.cast<int>(), allowMalformed: true),
    final List<dynamic> texts => texts.join('\n'),
    _ => '',
  };
  final text = cleanServerText(message);
  final time = int.tryParse('${entry['__REALTIME_TIMESTAMP']}');
  final source = entry['SYSLOG_IDENTIFIER'] ?? entry['_COMM'];
  return (
    time: time == null ? null : DateTime.fromMicrosecondsSinceEpoch(time),
    source: source is String ? source : null,
    text: text,
    level: _level(text, int.tryParse('${entry['PRIORITY']}')),
  );
}

LogLine? parseFileLine(String line) {
  final text = cleanServerText(line);
  return text.isEmpty
      ? null
      : (time: null, source: null, text: text, level: _level(text));
}
