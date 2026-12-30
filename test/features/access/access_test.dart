import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/storage/session_store.dart';
import 'package:aqvionai/features/access/view/access_bell.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_sidebar.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/servers/view_model/manual_connection_check.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  void signInAs(String role) => backend.account = {
        'username': 'neha@company.example',
        'name': 'Neha Singh',
        'plan': 'ENTERPRISE',
        'company': 'My Company',
        'role': role,
      };

  Map<String, dynamic> server(int id, String name, String access) => {
        ...savedServer(),
        'id': id,
        'name': name,
        'sshKeyName': 'aws.pem',
        'access': access,
      };

  Map<String, dynamic> request(int id, String status) => {
        'id': id,
        'userName': 'Neha Singh',
        'userEmail': 'neha@company.example',
        'serverId': id,
        'serverName': 'Live $id',
        'projectName': 'Web shop',
        'reason': 'Fix the payment page',
        'status': status,
        'requestedAt': '2026-12-30T10:00:00Z',
      };

  Future<void> openTerminal(WidgetTester tester) async {
    final item = find.descendant(
        of: find.byType(DashboardMenu), matching: find.text('SSH Terminal'));
    await tapAndSettle(tester, item);
  }

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('a user asks for access before connecting at $size',
        (tester) async {
      useScreenSize(tester, size);
      signInAs('READ_WRITE_USER');
      backend.servers.add(server(1, 'Live', 'NONE'));
      await showSettled(tester, const ServerListScreen());
      for (final button in ['Connect', 'Files', 'Activity', 'Services & Logs']) {
        expect(find.text(button), findsNothing);
      }
      Future<void> tapText(String text) async {
        await tester.ensureVisible(find.text(text).last);
        await tester.pumpAndSettle();
        await tapAndSettle(tester, find.text(text).last);
      }

      await tapText('Request access');
      expect(find.widgetWithText(TextFormField, 'Live'), findsOneWidget);
      await tapText('Send request');
      expect(find.text('Say why you need access'), findsOneWidget);
      expect(backend.accessRequests, isEmpty);
      await tester.enterText(field('Project name'), 'Web shop');
      await tester.enterText(
          field('Why do you need access?'), 'Fix the payment page');
      await tapText('Send request');
      expect(backend.accessRequests.single['reason'], 'Fix the payment page');
      expect(backend.accessRequests.single['projectName'], 'Web shop');

      expect(find.byType(AlertDialog), findsNothing);
      await tapText('Waiting for approval');
      expect(find.byType(AlertDialog), findsNothing, reason: 'asked already');

      backend.servers.single['access'] = 'DECLINED';
      await tester.ensureVisible(find.text('Refresh'));
      await tapAndSettle(tester, find.text('Refresh'));
      expect(find.text('Request again'), findsOneWidget);
      backend.servers.single['access'] = 'APPROVED';
      await tapAndSettle(tester, find.text('Refresh'));
      expect(find.text('Connect'), findsOneWidget);
      expect(find.text('Request again'), findsNothing);
    });

    testWidgets('an admin is told and decides at $size', (tester) async {
      useScreenSize(tester, size);
      signInAs('SUB_ADMIN');
      await showSettled(tester, const DashboardScreen());
      expect(find.byTooltip('Access requests'), findsOneWidget);

      // Noticed without doing anything.
      backend.accessRequests.addAll([
        request(1, 'PENDING'),
        request(2, 'PENDING'),
        request(3, 'APPROVED'),
      ]);
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      await tapAndSettle(
          tester, find.byTooltip('2 access requests are waiting'));
      expect(find.text('Waiting (2)'), findsOneWidget);
      expect(find.text('Fix the payment page'), findsWidgets);

      Future<void> press(Finder button) async {
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tapAndSettle(tester, button);
      }

      await press(find.text('Approve').first);
      expect(backend.accessRequests[0]['status'], 'APPROVED');
      await press(find.text('Disapprove').first);
      expect(backend.accessRequests[1]['status'], 'DECLINED');
      await tester.scrollUntilVisible(find.text('No requests are waiting.'), -100,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('No requests are waiting.'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Remove access').first, 100,
          scrollable: find.byType(Scrollable).first);
      await press(find.text('Remove access').first);
      expect(backend.accessRequests[0]['status'], 'APPROVED',
          reason: 'not confirmed yet');
      await tapAndSettle(tester, find.text('Remove'));
      expect(backend.accessRequests[0]['status'], 'DECLINED');
    });
  }

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('a user is told about decisions at $size', (tester) async {
      useScreenSize(tester, size);
      signInAs('READ_WRITE_USER');
      backend.servers.add(server(1, 'Live 1', 'PENDING'));
      backend.accessRequests.add(request(1, 'PENDING'));
      await showSettled(tester, const DashboardScreen());
      expect(find.byTooltip('My requests'), findsOneWidget);

      backend.accessRequests.single.addAll({
        'status': 'APPROVED',
        'decidedAt': '2026-12-30T11:00:00.123456Z',
        'seen': false,
      });
      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(backend.seenUntil, isEmpty, reason: 'not opened yet');
      await tapAndSettle(tester, find.byTooltip('1 request was decided'));
      expect(find.text('You can connect to this server now.'), findsOneWidget);
      expect(find.text('New'), findsOneWidget);
      expect(backend.seenUntil, ['2026-12-30T11:00:00.123456Z']);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byTooltip('My requests'), findsOneWidget);
      await tapAndSettle(tester, find.byTooltip('My requests'));
      expect(find.text('New'), findsNothing);
      expect(find.text('Approved'), findsOneWidget);
    });
  }

  testWidgets('an open server list shows a decision by itself',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('PLATFORM_ENGINEER');
    backend.servers.add(server(1, 'Live 1', 'PENDING'));
    backend.accessRequests.add(request(1, 'PENDING'));
    await showSettled(tester, const DashboardScreen());
    await tapAndSettle(tester, find.text('Server Management'));
    await tapAndSettle(tester, find.text('Server List'));
    expect(find.text('Connect'), findsNothing);
    backend.servers.single['access'] = 'APPROVED';
    backend.accessRequests.single.addAll({
      'status': 'APPROVED',
      'decidedAt': '2026-12-30T11:00:00Z',
      'seen': false,
    });
    await tester.pump(const Duration(seconds: 31));
    await tester.pumpAndSettle();
    expect(find.text('Connect'), findsOneWidget);
  });

  testWidgets('the bell is for admins, and rests once the login has run out',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('PLATFORM_ENGINEER');
    await showSettled(tester, const DashboardScreen());
    expect(find.text('Neha Singh'), findsOneWidget);
    expect(find.byType(AccessBell), findsNothing);
    expect(find.byType(DecisionBell), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    signInAs('ADMIN');
    await showSettled(tester, const DashboardScreen());
    expect(find.byType(AccessBell), findsOneWidget);
    final session =
        ProviderScope.containerOf(tester.element(find.byType(AccessBell)))
            .read(sessionStoreProvider);
    await session.save('old', const Duration(seconds: -1));
    final calls = backend.authorization.length;
    await tester.pump(const Duration(seconds: 61));
    expect(backend.authorization, hasLength(calls));
    await session.save('new', const Duration(hours: 1));
    await tester.pump(const Duration(seconds: 31));
    expect(backend.authorization, hasLength(calls + 1));
  });

  testWidgets('direct SSH stays hidden until a server is approved',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('PLATFORM_ENGINEER');
    backend.servers
        .addAll([server(1, 'Live', 'PENDING'), server(2, 'Test', 'NONE')]);
    await showSettled(tester, const DashboardScreen());
    final check =
        ProviderScope.containerOf(tester.element(find.byType(DashboardScreen)))
            .read(manualConnectionCheckProvider);
    await openTerminal(tester);
    expect(find.byType(TerminalScreen), findsNothing);
    expect(find.text('Another server'), findsNothing);
    await tapAndSettle(tester, find.text('Live'));
    expect(find.text('Choose a server'), findsOneWidget, reason: 'locked');
    await tapAndSettle(tester, find.text('Cancel'));
    await tester.runAsync(
        () => expectLater(check(), throwsA(isA<ApiException>())));

    backend.servers.first['access'] = 'APPROVED';
    await tester.runAsync(check);
    await openTerminal(tester);
    expect(find.text('Another server'), findsOneWidget);
    await tapAndSettle(tester, find.text('Live'));
    expect(find.byType(TerminalScreen), findsOneWidget);
    expect(ssh.openHosts, ['192.0.2.1']);
  });

  for (final role in ['ADMIN', 'SUB_ADMIN', null]) {
    testWidgets('role $role connects directly without asking', (tester) async {
      useScreenSize(tester, const Size(1248, 900));
      // Without a role: the account 'admin', which has no company or limits.
      if (role != null) signInAs(role);
      backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
      await showSettled(tester, const DashboardScreen());
      await tapAndSettle(tester, find.text('Server Management'));
      expect(find.text('Add Server'), findsOneWidget);
      await tapAndSettle(tester, find.text('Server List'));
      expect(find.text('Connect'), findsOneWidget);
      expect(find.text('+ Add server'), findsOneWidget);
      expect(find.byTooltip('Remove'), findsOneWidget);
      Navigator.pop(tester.element(find.byType(ServerListScreen)));
      await tester.pumpAndSettle();
      await openTerminal(tester);
      expect(find.byType(TerminalScreen), findsOneWidget);
      expect(find.text('Host / IP address'), findsOneWidget);
      expect(find.byType(DecisionBell, skipOffstage: false), findsNothing);
    });
  }
}
