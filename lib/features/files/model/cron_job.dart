/// A line of the user's crontab that runs a command.
class CronJob {
  const CronJob({
    required this.schedule,
    required this.command,
    required this.line,
  });

  /// Five fields such as `0 2 * * *`, or a name such as `@daily`.
  final String schedule;
  final String command;

  /// The whole line as stored, to find it again.
  final String line;

  static final _format =
      RegExp(r'^\s*(@[a-z]+|\S+\s+\S+\s+\S+\s+\S+\s+\S+)\s+(.+?)\s*$');
  static final _variable = RegExp(r'^\s*[A-Za-z_"][\w"]*\s*=');
  static final _field = RegExp(r'^[\d*/,\-A-Za-z]+$');
  static const _names = {
    '@reboot': 'At startup',
    '@hourly': 'Every hour',
    '@daily': 'Daily 00:00',
    '@midnight': 'Daily 00:00',
    '@weekly': 'Sundays 00:00',
    '@monthly': 'Monthly, day 1, 00:00',
    '@yearly': 'Yearly, 1 Jan, 00:00',
    '@annually': 'Yearly, 1 Jan, 00:00',
  };
  static const _weekdays = [
    'Sundays',
    'Mondays',
    'Tuesdays',
    'Wednesdays',
    'Thursdays',
    'Fridays',
    'Saturdays',
    'Sundays',
  ];

  /// Null for lines that are not jobs: comments, settings and empty lines.
  static CronJob? parse(String line) {
    if (line.trimLeft().startsWith('#') || _variable.hasMatch(line)) {
      return null;
    }
    final match = _format.firstMatch(line);
    if (match == null) return null;
    return CronJob(
      schedule: match[1]!.split(RegExp(r'\s+')).join(' '),
      command: match[2]!,
      line: line,
    );
  }

  /// Whether cron is likely to accept [schedule]. The server decides.
  static bool isSchedule(String schedule) {
    if (_names.containsKey(schedule)) return true;
    final fields = schedule.split(RegExp(r'\s+'));
    return fields.length == 5 && fields.every(_field.hasMatch);
  }

  /// The schedule in words, or null for one too complex to describe.
  static String? describe(String schedule) {
    if (_names[schedule] case final name?) return name;
    final fields = schedule.split(' ');
    if (fields.length != 5) return null;
    final [minute, hour, day, month, weekday] = fields;
    if (month != '*') return null;
    final everyDay = day == '*' && weekday == '*';

    if (hour == '*' && everyDay) {
      if (minute == '*') return 'Every minute';
      if (minute.startsWith('*/')) {
        final step = int.tryParse(minute.substring(2));
        // Other steps start again each hour, so they are not regular.
        return step != null && step > 0 && 60 % step == 0
            ? 'Every $step min'
            : null;
      }
      final at = int.tryParse(minute);
      return at == null ? null : 'Hourly at :${'$at'.padLeft(2, '0')}';
    }
    final (h, m) = (int.tryParse(hour), int.tryParse(minute));
    if (h == null || m == null) return null;
    final time = '${'$h'.padLeft(2, '0')}:${'$m'.padLeft(2, '0')}';
    if (everyDay) return 'Daily $time';
    if (day == '*') {
      if (weekday == '1-5') return 'Weekdays $time';
      final number = int.tryParse(weekday);
      return number != null && number >= 0 && number <= 7
          ? '${_weekdays[number]} $time'
          : null;
    }
    final number = int.tryParse(day);
    return number != null && weekday == '*'
        ? 'Monthly, day $number, $time'
        : null;
  }
}
