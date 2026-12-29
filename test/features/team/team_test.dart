import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_sidebar.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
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

      await tapAndSettle(
          tester, find.byTooltip('Remove ravi@company.example'));
      expect(backend.team, hasLength(2), reason: 'not confirmed yet');
      await tapAndSettle(tester, find.text('Remove'));
      expect(backend.team, hasLength(1));
      expect(find.text('ravi@company.example'), findsNothing);
    });
  }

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
