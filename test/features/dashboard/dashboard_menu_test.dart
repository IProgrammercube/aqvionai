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
    await tapAndSettle(tester, inMenu('Docker Management'));
    expect(find.text('Docker Management is not available yet'), findsOneWidget);
    expect(find.byType(DashboardMenu), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
    await tapAndSettle(tester, inMenu('SSH Terminal'));
    expect(find.byType(TerminalScreen), findsOneWidget);
    await tapAndSettle(tester, find.text('Home'));
    expect(find.byType(DashboardMenu), findsNothing);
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
}
