import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/services/data/log_parser.dart';
import 'package:aqvionai/features/services/data/server_services.dart';
import 'package:aqvionai/features/services/model/server_service.dart';
import 'package:aqvionai/features/services/view/log_screen.dart';
import 'package:aqvionai/features/services/view/services_screen.dart';

import '../../support/fake_services.dart';
import '../../support/test_app.dart';

Future<ServerServices> connected() async => ServerServices(await ssh.connect(
    host: 'h',
    username: 'ec2-user',
    key: const SshKeyFile(name: 'k', privateKey: 'k')));

Future<void> openServicesScreen(WidgetTester tester,
    {Size size = const Size(1400, 1000)}) async {
  useScreenSize(tester, size);
  backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
  await showSettled(tester, const ServerListScreen());
  await tester.ensureVisible(find.text('Services & Logs'));
  await tapAndSettle(tester, find.text('Services & Logs'));
}

/// A button in the row of a service.
Finder inRow(String service, String text) => find.descendant(
    of: find.byKey(ValueKey(service)), matching: find.text(text));

Future<FakeLog> openLog(WidgetTester tester, String service) async {
  await tapAndSettle(tester, inRow(service, 'View log'));
  return ssh.services.logs.last;
}

Future<void> arrive(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

void main() {
  setUp(resetFakes);

  test('reads the services, failed ones first', () async {
    final services = await connected();
    final list = await services.read();
    expect([for (final s in list) '${s.name} ${s.status.name}'], [
      'app failed',
      'nginx failed',
      'crond running',
      'mysqld running',
      'sshd running',
      'setup finished',
      'redis stopped',
    ], reason: 'with redis, which was never started, but without templates');
    final byName = {for (final s in list) s.name: s};
    expect(byName['mysqld']!.runningFor, const Duration(seconds: 600));
    expect(byName['crond']!.runningFor, const Duration(milliseconds: 10500));
    expect(byName['nginx']!.runningFor, isNull);
    expect(byName['nginx']!.description, 'The nginx program');
    expect(byName['nginx']!.startsWithServer, isFalse);
    expect(byName['sshd']!.startsWithServer, isNull);
    expect({for (final s in list) if (s.isProtected) s.name}, {'sshd'});
    expect(services.canControl, isTrue);
    await expectLater(services.control(byName['sshd']!, ServiceAction.stop),
        throwsA(isA<SshException>()));
    expect(ssh.services.controlled, isEmpty);
  });

  test('says when the server has no systemd', () async {
    ssh.services.access = null;
    await expectLater(
        (await connected()).read(),
        throwsA(isA<SshException>()
            .having((e) => e.message, 'message', contains('systemd'))));
  });

  test('log entries are cleaned and rated', () {
    LogLine parse(Map<String, Object?> entry) =>
        parseJournalLine(jsonEncode(entry))!;
    final line = parse({
      '__REALTIME_TIMESTAMP': '1798500000000000',
      'SYSLOG_IDENTIFIER': 'web',
      'PRIORITY': '6',
      'MESSAGE': utf8.encode('\x1b[31mCafé\x1b[0m\tready'),
    });
    expect(line.text, 'Café    ready');
    expect(line.source, 'web');
    expect(line.time, DateTime.fromMicrosecondsSinceEpoch(1798500000000000));
    expect(line.level, LogLevel.normal);
    expect(parse({'PRIORITY': '3', 'MESSAGE': 'x'}).level, LogLevel.error);
    expect(parse({'PRIORITY': '4', 'MESSAGE': 'x'}).level, LogLevel.warning);
    expect(parse({'MESSAGE': 'nginx: [emerg] unknown'}).level, LogLevel.error);
    expect(parse({'MESSAGE': null}).text, '');
    expect(parseJournalLine('-- No entries --'), isNull);
    expect(parseFileLine('2026 [Warning] slow')!.level, LogLevel.warning);
    expect(parseFileLine('terror-free')!.level, LogLevel.normal);
  });

  testWidgets('the menu opens the services, which are kept up to date',
      (tester) async {
    useScreenSize(tester, const Size(1400, 1800));
    backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
    await showSettled(tester, const DashboardScreen());
    await tapAndSettle(tester, find.text('Services & Logs'));
    await tapAndSettle(tester, find.text('Café'));
    expect(find.byType(ServicesScreen), findsOneWidget);
    expect(find.textContaining('2 failed'), findsOneWidget);
    expect(inRow('sshd', 'Stop'), findsNothing);
    expect(inRow('mysqld', 'For 10 min · Starts with the server'),
        findsOneWidget);

    ssh.services.states['mysqld'] = 'failed failed';
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 failed'), findsOneWidget);

    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'Stopped'));
    expect(find.text('redis'), findsOneWidget);
    expect(find.text('mysqld'), findsNothing);
    await tapAndSettle(tester, find.widgetWithText(ChoiceChip, 'All'));
    await tester.enterText(find.byType(TextField), 'nginx prog');
    await tester.pumpAndSettle();
    expect(find.text('nginx'), findsOneWidget);
    expect(find.text('redis'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Close tab'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Disconnect'));
    final readings = ssh.services.readings;
    await tester.pump(const Duration(seconds: 20));
    expect(ssh.services.readings, readings, reason: 'stops with the screen');
    expect(ssh.openHosts, isEmpty);
  });

  testWidgets('stopping and restarting ask first', (tester) async {
    await openServicesScreen(tester);
    await tapAndSettle(tester, inRow('mysqld', 'Stop'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.services.controlled, isEmpty);
    await tapAndSettle(tester, inRow('mysqld', 'Stop'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Stop'));
    expect(ssh.services.controlled, ['stop mysqld']);
    expect(inRow('mysqld', 'Stopped'), findsOneWidget);
    expect(find.text('mysqld was stopped.'), findsOneWidget);

    await tapAndSettle(tester, inRow('crond', 'Restart'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Restart'));
    await tapAndSettle(tester, inRow('redis', 'Start'));
    expect(ssh.services.controlled,
        ['stop mysqld', 'restart crond', 'start redis']);
    expect(inRow('redis', 'Running'), findsOneWidget);
  });

  testWidgets('a service that does not start leads to its log',
      (tester) async {
    await openServicesScreen(tester);
    // It starts, but ends at once.
    ssh.services.afterStart = 'failed failed';
    await tapAndSettle(tester, inRow('nginx', 'Start'));
    expect(find.textContaining('nginx did not start'), findsOneWidget);
    await tapAndSettle(tester, find.widgetWithText(SnackBarAction, 'View log'));
    expect(find.byType(LogScreen), findsOneWidget);
    expect(ssh.services.logs.single.command, contains('nginx.service'));
    await tapAndSettle(tester, find.byType(BackButton));

    ssh.services.controlExitCode = 1;
    await tapAndSettle(tester, inRow('redis', 'Start'));
    expect(find.textContaining('did not allow this'), findsOneWidget);
  });

  testWidgets('without sudo, services can only be viewed', (tester) async {
    ssh.services.access = 'user';
    await openServicesScreen(tester);
    expect(find.textContaining('You can look'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
    expect(find.text('Stop'), findsNothing);
    final log = await openLog(tester, 'nginx');
    expect(log.command, isNot(contains('sudo')));
  });

  testWidgets('a log is live and can be searched, filtered and downloaded',
      (tester) async {
    ssh.services.logFiles = ['/var/log/nginx/error.log'];
    await openServicesScreen(tester);
    final log = await openLog(tester, 'nginx');
    expect(log.command, contains('sudo -n sh -c'));
    expect(find.text('No entries yet. New ones appear here.'), findsOneWidget);
    log
      ..entry('Starting')
      ..entry('[emerg] unknown directive')
      ..entry('Stopped');
    await arrive(tester);
    expect(find.text('Starting'), findsOneWidget);
    await tapAndSettle(tester, find.text('Errors only'));
    expect(find.text('Starting'), findsNothing);
    expect(find.text('[emerg] unknown directive'), findsOneWidget);
    await tapAndSettle(tester, find.text('Errors only'));
    await tester.enterText(find.byType(TextField), 'stopp');
    await tester.pumpAndSettle();
    expect(find.text('Stopped'), findsOneWidget);
    expect(find.text('Starting'), findsNothing);
    await tester.enterText(find.byType(TextField), '');

    await tapAndSettle(tester, find.text('Download'));
    await tester.tap(find.text('Last 7 days'));
    await tester.pump();
    final download = ssh.services.logs.last;
    expect(download.command, contains('--since=-7d'));
    download
      ..write('the whole log')
      ..end();
    await tester.pumpAndSettle();
    expect(local.saved, {'nginx.log': 'the whole log'});

    await tapAndSettle(tester, find.byTooltip('Choose a log'));
    await tapAndSettle(tester, find.text('/var/log/nginx/error.log'));
    expect(log.stopped, isTrue);
    final file = ssh.services.logs.last;
    expect(file.command, contains('tail'));
    file.write('from the file\n');
    await arrive(tester);
    expect(find.text('from the file'), findsOneWidget);
    expect(find.text('Starting'), findsNothing);

    file.end();
    await tester.pumpAndSettle();
    expect(find.text('The live log has ended.'), findsOneWidget);
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.text('Live'), findsOneWidget);
    await tapAndSettle(tester, find.byType(BackButton));
    expect(ssh.services.logs.last.stopped, isTrue);
  });

  testWidgets('new lines do not move older ones that are being read',
      (tester) async {
    await openServicesScreen(tester);
    final log = await openLog(tester, 'crond');
    for (var i = 0; i < 6000; i++) {
      log.entry('line $i');
    }
    await arrive(tester);
    expect(find.text('line 5999'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(find.text('line 5999'), findsNothing);
    final shown = tester.getTopLeft(find.text('line 5970'));
    log.entry('brand new');
    await arrive(tester);
    expect(tester.getTopLeft(find.text('line 5970')), shown);
    await tapAndSettle(tester, find.text('Newest'));
    expect(find.text('brand new'), findsOneWidget);
    expect(find.text('Newest'), findsNothing);
  });

  testWidgets('phone: everything fits', (tester) async {
    await openServicesScreen(tester, size: const Size(360, 740));
    await Scrollable.ensureVisible(
        tester.element(find.byTooltip('Actions for mysqld')),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byTooltip('Actions for mysqld'));
    await tapAndSettle(tester, find.text('Restart'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Restart'));
    expect(ssh.services.controlled, ['restart mysqld']);
    await tapAndSettle(tester, find.byTooltip('Actions for mysqld'));
    await tapAndSettle(tester, find.text('View log'));
    ssh.services.logs.single.entry('A long line that has to wrap ' * 5);
    await arrive(tester);
    expect(find.textContaining('A long line'), findsOneWidget);
  });
}
