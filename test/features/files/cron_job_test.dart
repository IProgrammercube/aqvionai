import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/files/model/cron_job.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';

void main() {
  test('finds the jobs among other lines', () {
    for (final line in ['', '# 0 2 * * * x', 'PATH=/a b c d e f', 'nonsense']) {
      expect(CronJob.parse(line), isNull, reason: line);
    }
    final job = CronJob.parse('*/5  *\t* * *   echo "a  b" # c ')!;
    expect(job.schedule, '*/5 * * * *');
    expect(job.command, 'echo "a  b" # c');
    expect(CronJob.parse('@daily /x')!.command, '/x');
    // An assignment inside the command is still a job.
    expect(CronJob.parse('0 1 * * * A=b /x')!.command, 'A=b /x');
  });

  test('describes common schedules and leaves the others alone', () {
    const words = {
      '0 2 * * *': 'Daily 02:00',
      '*/15 * * * *': 'Every 15 min',
      '0 0 * * 0': 'Sundays 00:00',
      '30 9 * * 1-5': 'Weekdays 09:30',
      '5 * * * *': 'Hourly at :05',
      '0 3 1 * *': 'Monthly, day 1, 03:00',
      '@reboot': 'At startup',
      '*/7 * * * *': null,
      '0 0 1 * 1': null,
      '0 2 * 6 *': null,
      '0 0 * * 9': null,
    };
    words.forEach((schedule, text) =>
        expect(CronJob.describe(schedule), text, reason: schedule));
  });

  test('rejects schedules that would break the crontab', () {
    expect(CronJob.isSchedule('0 2 * * *'), isTrue);
    expect(CronJob.isSchedule('0 0 1,15 jan-mar MON'), isTrue);
    expect(CronJob.isSchedule('@daily'), isTrue);
    for (final bad in ['', '0 2 * *', '0 2 * * * *', '@never', r'0 $x * * *']) {
      expect(CronJob.isSchedule(bad), isFalse, reason: bad);
    }
  });

  test('sizes are readable', () {
    expect(formatSize(0), '0 B');
    expect(formatSize(4096), '4 KB');
    expect(formatSize(1288490189), '1.2 GB');
    expect(formatSize(1024 * 1024 - 1), '1 MB');
    expect(formatSize(107374182400), '100 GB');
  });
}
