import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_sidebar.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/team/view/member_screen.dart';
import 'package:aqvionai/features/team/view/team_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  void signInAs(String role) {
    backend.account = {
      'username': 'priya@company.example',
      'name': 'Priya Sharma',
      'plan': 'ENTERPRISE',
      'company': 'My Company',
      'role': role,
    };
    backend.team.add({
      'id': 1,
      'username': 'priya@company.example',
      'name': 'Priya Sharma',
      'role': role,
      'createdAt': '2026-12-01T10:00:00Z',
      'removable': false,
    });
  }

  Future<void> openMenuItem(WidgetTester tester, String title) async {
    final menu = find.byTooltip('Open navigation menu');
    if (menu.evaluate().isNotEmpty) await tapAndSettle(tester, menu);
    final item = find.descendant(
        of: find.byType(DashboardMenu), matching: find.text(title));
    await tester.scrollUntilVisible(item, 200,
        scrollable: find.descendant(
            of: find.byType(DashboardMenu), matching: find.byType(Scrollable)));
    await tester.ensureVisible(item);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, item);
  }

  for (final size in const [Size(1248, 746), Size(320, 640)]) {
    testWidgets('an admin adds and removes a user at $size', (tester) async {
      useScreenSize(tester, size);
      signInAs('ADMIN');
      await showSettled(tester, const DashboardScreen());
      expect(find.text('Admin'), findsOneWidget);
      await openMenuItem(tester, 'Users & Roles');
      expect(find.text('My Company'), findsOneWidget);
      expect(find.text('1 user'), findsOneWidget);
      expect(find.text('Priya Sharma (you)'), findsOneWidget);
      expect(find.byIcon(Icons.delete_outline_rounded), findsNothing);

      Future<void> save() => tapAndSettle(
          tester,
          find.descendant(
              of: find.byType(AlertDialog),
              matching: find.widgetWithText(FilledButton, 'Add user')));
      await tapAndSettle(tester, find.text('Add user'));
      expect(
          find.descendant(
              of: find.byType(AlertDialog), matching: find.text('My Company')),
          findsOneWidget);
      await save();
      expect(find.text('Enter the name'), findsOneWidget);
      expect(backend.team, hasLength(1));

      await tester.enterText(field('Name'), 'Ravi Kumar');
      await tester.enterText(field('Email'), 'priya@company.example');
      await tester.enterText(field('Password'), '1');
      await tester.ensureVisible(find.text('Sub-admin'));
      await tapAndSettle(tester, find.text('Sub-admin'));
      await save();
      expect(find.text('This email address already has an account'),
          findsOneWidget);
      await tester.enterText(field('Email'), 'ravi@company.example');
      await save();
      expect(find.byType(AlertDialog), findsNothing);
      expect(backend.team.last['role'], 'SUB_ADMIN');
      expect(find.text('2 users'), findsOneWidget);
      expect(find.text('ravi@company.example'), findsOneWidget);

      final remove = find.byTooltip('Remove ravi@company.example');
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, remove);
      expect(backend.team, hasLength(2), reason: 'not confirmed yet');
      await tapAndSettle(tester, find.text('Remove'));
      expect(backend.team, hasLength(1));
      expect(find.text('ravi@company.example'), findsNothing);
    });
  }

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('a click on a user shows servers and requests at $size',
        (tester) async {
      useScreenSize(tester, size);
      signInAs('ADMIN');
      backend.team.add({
        'id': 2,
        'username': 'neha@company.example',
        'name': 'Neha Singh',
        'role': 'READ_WRITE_USER',
        'createdAt': '2026-12-02T10:00:00Z',
        'removable': true,
      });
      for (final (i, name) in ['Live', 'Database', 'Test'].indexed) {
        backend.servers.add({...savedServer(), 'id': i + 1, 'name': name});
      }
      for (final (i, status) in ['APPROVED', 'PENDING'].indexed) {
        backend.accessRequests.add({
          'id': i + 1,
          'userName': 'Neha Singh',
          'userEmail': 'neha@company.example',
          'serverId': i + 1,
          'serverName': ['Live', 'Database'][i],
          'projectName': 'Web shop',
          'reason': 'Reason $i',
          'status': status,
          'requestedAt': '2026-12-30T10:00:00Z',
        });
      }
      await showSettled(tester, const DashboardScreen());
      await openMenuItem(tester, 'Users & Roles');
      final list = find
          .descendant(
              of: find.byType(TeamScreen), matching: find.byType(Scrollable))
          .first;
      await tester.enterText(find.byType(TextField), 'nobody');
      await tester.pumpAndSettle();
      expect(find.text('No user matches your search.'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'neha');
      await tester.pumpAndSettle();
      expect(find.text('Priya Sharma (you)'), findsNothing);
      await tester.scrollUntilVisible(find.text('1 request waiting'), 80,
          scrollable: list);
      expect(find.text('Live'), findsOneWidget);
      await tester.ensureVisible(find.text('Neha Singh'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Neha Singh'));

      Future<void> show(String text) async {
        final page = find
            .descendant(
                of: find.byType(MemberScreen),
                matching: find.byType(Scrollable))
            .first;
        // From the top, as scrolling only goes down.
        tester.state<ScrollableState>(page).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text(text), 80, scrollable: page);
        await tester.pumpAndSettle();
      }

      expect(find.text('Connect to servers after approval'), findsOneWidget);
      await show('Waiting for a decision (1)');
      await show('Approve');
      await tester.ensureVisible(find.text('Approve'));
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Approve'));
      expect(backend.accessRequests.last['status'], 'APPROVED');
      await show('Can connect to (2)');
      await show('Not requested (1)');
      await show('Test');
    });
  }

  testWidgets('an admin is shown with every server', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('ADMIN');
    backend.servers.add({...savedServer(), 'name': 'Live'});
    await showSettled(tester, const DashboardScreen());
    await openMenuItem(tester, 'Users & Roles');
    expect(find.text('All servers'), findsOneWidget);
    await tapAndSettle(tester, find.text('Priya Sharma (you)'));
    expect(find.text('Servers (1)'), findsOneWidget);
    expect(find.text('Live'), findsOneWidget);
    expect(find.text('Remove user'), findsNothing);
  });

  testWidgets('a sub-admin is not offered to add sub-admins', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('SUB_ADMIN');
    await showSettled(tester, const DashboardScreen());
    await openMenuItem(tester, 'Users & Roles');
    await tapAndSettle(tester, find.text('Add user'));
    Finder role(String name) => find.descendant(
        of: find.byType(AlertDialog), matching: find.text(name));
    expect(role('Sub-admin'), findsNothing);
    expect(role('Platform Engineer'), findsOneWidget);
    expect(role('Read-write User'), findsOneWidget);
  });

  testWidgets('other users see the servers but manage nothing',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    signInAs('READ_WRITE_USER');
    backend.servers.add(savedServer());
    await showSettled(tester, const DashboardScreen());
    await openMenuItem(tester, 'Server Management');
    expect(find.text('Add Server'), findsNothing);
    await openMenuItem(tester, 'Server List');
    expect(find.byType(ServerListScreen), findsOneWidget);
    expect(find.text('Connect'), findsOneWidget);
    expect(find.text('+ Add server'), findsNothing);
    expect(find.byTooltip('Remove'), findsNothing);

    Navigator.pop(tester.element(find.byType(ServerListScreen)));
    await tester.pumpAndSettle();
    await openMenuItem(tester, 'Users & Roles');
    expect(find.byType(TeamScreen), findsNothing);
    expect(find.textContaining('is for admins'), findsOneWidget);
  });
}
