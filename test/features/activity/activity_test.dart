import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/activity/data/activity_reader.dart';
import 'package:aqvionai/features/activity/view/activity_screen.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/activity/view/live_chart.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';

import '../../support/test_app.dart';

Future<ActivityReader> reader() async => ActivityReader(await ssh.connect(
    host: 'h',
    username: 'ubuntu',
    key: const SshKeyFile(name: 'k', privateKey: 'k')));

/// Opens the screen and waits for the second reading, which has rates.
Future<void> openActivityScreen(WidgetTester tester,
    {Size size = const Size(1400, 1800)}) async {
  useScreenSize(tester, size);
  backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
  await showSettled(tester, const ServerListScreen());
  await tapAndSettle(tester, find.text('Activity'));
  await next(tester, 1);
}

Future<void> next(WidgetTester tester, [int seconds = 2]) async {
  await tester.pump(Duration(seconds: seconds));
  await tester.pumpAndSettle();
}

void main() {
  setUp(resetFakes);

  group('reading', () {
    test('rates come from the difference between two readings', () async {
      final activity = await reader();
      final first = await activity.read();
      expect(first.cpu, isNull);
      expect(first.network, isNull);
      expect(first.system, 'Ubuntu 24.04.1 LTS');
      expect(first.uptime, const Duration(days: 3, hours: 4));
      expect(first.load, [0.52, 0.31, 0.20]);
      expect(first.memory.used, 2500000 * 1024);

      final second = await activity.read();
      expect(second.cpu, 30);
      expect(second.cores, [50, 10]);
      expect(second.network, (incoming: 1048576.0, outgoing: 524288.0),
          reason: 'without lo and docker0');
      expect(second.diskSpeed, (incoming: 1048576.0, outgoing: 2097152.0),
          reason: 'partitions are not counted twice');
      expect([for (final disk in second.disks) disk.folder],
          ['/', '/boot/efi']);
    });

    test('lists real processes with their live CPU use', () async {
      final activity = await reader();
      await activity.read();
      ssh.activity.processes.add((
        id: 950, parent: 1, name: 'new', user: 'ubuntu', //
        ticks: 0, started: 8000, kilobytes: 10, command: 'new',
      ));
      ssh.activity.growth[950] = 40;
      final processes = {
        for (final p in (await activity.read()).processes) p.id: p,
      };
      expect(processes.keys, [1, 700, 812, 900, 950],
          reason: 'without the kernel and the reading itself');
      expect(processes[900]!.name, 'my (odd) app');
      expect(processes[900]!.cpu, 20);
      expect(processes[950]!.cpu, 10);
      expect({for (final p in processes.values) if (p.canStop) p.id},
          {900, 950}, reason: 'not of others, and never the connection');
    });

    test('after a pause, rates start again', () async {
      final activity = await reader();
      await activity.read();
      activity.restart();
      expect((await activity.read()).cpu, isNull);
    });

    test('says when the server is not Linux', () async {
      ssh.activity.isLinux = false;
      await expectLater(
          (await reader()).read(),
          throwsA(isA<SshException>().having(
              (e) => e.message, 'message', contains('Only Linux'))));
    });
  });

  testWidgets('the menu asks for a server and shows live values',
      (tester) async {
    useScreenSize(tester, const Size(1400, 1800));
    backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
    await showSettled(tester, const DashboardScreen());
    await tapAndSettle(tester, find.text('Server Activity'));
    await tapAndSettle(tester, find.text('Café'));
    expect(find.byType(ActivityScreen), findsOneWidget);
    expect(find.text('63%'), findsWidgets, reason: 'memory needs no rate');
    await next(tester, 1);
    expect(find.text('30%'), findsWidgets);
    expect(find.text('↓ 1 MB/s'), findsOneWidget);
    expect(find.text('↑ 512 KB/s sent'), findsOneWidget);
    expect(find.textContaining('running for 3 days 4 h'), findsOneWidget);
    expect(find.text('Very high'), findsNothing);

    ssh.activity
      ..busy = [200, 200]
      ..readings = 500
      ..diskUsedKilobytes = 19000000;
    await next(tester);
    await next(tester);
    expect(find.text('Very high'), findsWidgets);
    expect(tester.widget<LiveChart>(find.byType(LiveChart).first).times,
        hasLength(3));

    await tapAndSettle(tester, find.byTooltip('Close tab'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Disconnect'));
    final readings = ssh.activity.readings;
    await next(tester, 20);
    expect(ssh.activity.readings, readings, reason: 'stops with the screen');
    expect(ssh.openHosts, isEmpty);
  });

  testWidgets('can be paused, resumed and slowed down', (tester) async {
    await openActivityScreen(tester);
    await tapAndSettle(tester, find.text('Pause'));
    var readings = ssh.activity.readings;
    await next(tester, 30);
    expect(ssh.activity.readings, readings);
    expect(find.text('Paused'), findsOneWidget);
    await tapAndSettle(tester, find.text('Resume'));
    await next(tester, 1);
    expect(ssh.activity.readings, readings + 2);

    await tapAndSettle(tester, find.text('Every 2 seconds'));
    await tapAndSettle(tester, find.text('Every 10 seconds'));
    readings = ssh.activity.readings;
    await next(tester, 8);
    expect(ssh.activity.readings, readings);
    await next(tester, 2);
    expect(ssh.activity.readings, readings + 1);
  });

  testWidgets('processes can be sorted, searched and stopped', (tester) async {
    await openActivityScreen(tester);
    double top(String name) => tester.getTopLeft(find.text(name)).dy;
    expect(top('my (odd) app'), lessThan(top('mysqld')));
    await tapAndSettle(tester, find.text('Memory').last);
    // The sort buttons and the column title share the word.
    await tapAndSettle(
        tester,
        find.descendant(
            of: find.byWidgetPredicate((w) => w is SegmentedButton),
            matching: find.text('Memory')));
    expect(top('mysqld'), lessThan(top('my (odd) app')));

    await tester.enterText(find.byType(TextField), 'server.js');
    await tester.pumpAndSettle();
    expect(find.text('mysqld'), findsNothing);
    await tapAndSettle(tester, find.byTooltip('Process actions'));
    await tapAndSettle(tester, find.text('Stop'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.activity.stopped, isEmpty);

    await tapAndSettle(tester, find.byTooltip('Process actions'));
    await tapAndSettle(tester, find.text('Force stop'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Force stop'));
    expect(ssh.activity.stopped.single, contains('kill -KILL 900'));
    expect(ssh.activity.stopped.single, contains('1200'));

    ssh.activity.stopExitCode = 17;
    ScaffoldMessenger.of(tester.element(find.byType(LiveChart).first))
        .clearSnackBars();
    await tapAndSettle(tester, find.byTooltip('Process actions'));
    await tapAndSettle(tester, find.text('Stop'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Stop'));
    expect(find.text('This process has already ended.'), findsOneWidget);
  });

  testWidgets('phone: everything fits, and a lost connection can be resumed',
      (tester) async {
    await openActivityScreen(tester, size: const Size(360, 740));
    for (var i = 0; i < 4; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -3000));
      await tester.pumpAndSettle();
    }
    expect(find.text('my (odd) app'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 20000));
    await tester.pumpAndSettle();
    ssh.connections.single.close();
    await tester.pumpAndSettle();
    expect(find.textContaining('Disconnected from'), findsOneWidget);
    await tapAndSettle(tester, find.text('Reconnect'));
    await next(tester, 1);
    expect(find.text('30%'), findsWidgets);
  });

  test('values are readable', () {
    expect(formatPercent(null), '–');
    expect(formatPercent(0), '0%');
    expect(formatPercent(3.14), '3.1%');
    expect(formatPercent(9.97), '10%');
    expect(formatUptime(const Duration(days: 1, hours: 2)), '1 day 2 h');
    expect(formatUptime(const Duration(minutes: 125)), '2 h 5 min');
  });
}
