import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_sidebar.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  Finder inMenu(String text) => find.descendant(
      of: find.byType(DashboardMenu), matching: find.text(text));

  testWidgets('wide: menu opens the servers and terminal screens',
      (tester) async {
    useScreenSize(tester, const Size(1248, 746));
    await showSettled(tester, const DashboardScreen());
    expect(inMenu('Add Server'), findsNothing);
    await tapAndSettle(tester, inMenu('Server Management'));

    for (final (item, screen) in [
      ('Add Server', AddServerScreen),
      ('Server List', ServerListScreen),
    ]) {
      await tapAndSettle(tester, inMenu(item));
      expect(find.byType(screen), findsOneWidget);
      Navigator.pop(tester.element(find.byType(screen)));
      await tester.pumpAndSettle();
    }
    await tapAndSettle(tester, inMenu('SSH Terminal'));
    expect(find.byType(TerminalScreen), findsOneWidget);
  });

  testWidgets('mobile: drawer closes when a screen or notice opens',
      (tester) async {
    useScreenSize(tester, const Size(360, 700));
    await showSettled(tester, const DashboardScreen());

    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
    await tapAndSettle(tester, inMenu('Kubernetes'));
    expect(find.text('Kubernetes is not available yet'), findsOneWidget);
    expect(find.byType(DashboardMenu), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
    await tapAndSettle(tester, inMenu('SSH Terminal'));
    expect(find.byType(TerminalScreen), findsOneWidget);
    await tapAndSettle(tester, find.text('Home'));
    expect(find.byType(DashboardMenu), findsNothing);
  });

  testWidgets('items under Docker are in view once it is opened',
      (tester) async {
    useScreenSize(tester, const Size(1200, 700));
    await showSettled(tester, const DashboardScreen());
    await tapAndSettle(tester, inMenu('Docker'));
    expect(inMenu('Build from Git').hitTestable(), findsOneWidget);
    expect(inMenu('Multiple Services'), findsOneWidget);
    expect(inMenu('Images').hitTestable(), findsOneWidget);
    expect(inMenu('Soon'), findsWidgets);
  });

  testWidgets('every menu item can be reached on a short window',
      (tester) async {
    useScreenSize(tester, const Size(900, 420));
    await showSettled(tester, const DashboardScreen());
    await tester.scrollUntilVisible(inMenu('Settings'), 200,
        scrollable: find.descendant(
            of: find.byType(DashboardMenu), matching: find.byType(Scrollable)));
    expect(inMenu('Settings'), findsOneWidget);
    expect(inMenu('Log out'), findsOneWidget);
  });

  for (final size in const [Size(1248, 746), Size(320, 640)]) {
    Future<void> showAccount(
        WidgetTester tester, Map<String, dynamic> account) async {
      useScreenSize(tester, size);
      backend.account = account;
      await showSettled(tester, const DashboardScreen());
    }

    String endIn(Duration time) =>
        DateTime.now().add(time).toUtc().toIso8601String();

    testWidgets('header shows a trial with its days left at $size',
        (tester) async {
      await showAccount(tester, {
        'username': 'amit@mail.example',
        'name': 'Amit Verma',
        'plan': 'TRIAL',
        'expiresAt': endIn(const Duration(days: 13, hours: 5)),
      });
      expect(find.text('Amit Verma'), findsOneWidget);
      expect(find.text('amit@mail.example'), findsOneWidget);
      expect(find.text('Free trial'), findsOneWidget);
      expect(find.text('14 days left'), findsOneWidget);
    });

    testWidgets('header shows the last day and the end at $size',
        (tester) async {
      await showAccount(tester,
          {'plan': 'TRIAL', 'expiresAt': endIn(const Duration(hours: 3))});
      expect(find.text('Last day'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      backend.planActive = false;
      await showAccount(tester,
          {'plan': 'TRIAL', 'expiresAt': endIn(const Duration(hours: -3))});
      // Behind the plans, which open by themselves then.
      expect(find.text('Ended', skipOffstage: false), findsOneWidget);
    });

    testWidgets('header shows a company at $size', (tester) async {
      await showAccount(tester, {
        'username': 'priya@a-company-with-a-long-name.example',
        'name': 'Priya Sharma',
        'plan': 'ENTERPRISE',
        'company': 'My Company',
      });
      expect(find.text('Enterprise'), findsOneWidget);
      expect(find.textContaining('My Company · priya@'), findsOneWidget);
      expect(find.textContaining('left'), findsNothing);
    });
  }

  testWidgets('header offers a retry, and shows an account without a plan',
      (tester) async {
    useScreenSize(tester, const Size(1248, 746));
    backend.offline = true;
    await showSettled(tester, const DashboardScreen());
    backend.offline = false;
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.text('admin'), findsOneWidget);
    expect(find.text('No limits'), findsOneWidget);
  });
}
