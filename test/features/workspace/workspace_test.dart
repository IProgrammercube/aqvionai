import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';

import 'package:aqvionai/features/auth/view/server_login_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/files/view/file_manager_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';
import 'package:aqvionai/features/workspace/view/workspace_bar.dart';

import '../../support/test_app.dart';

String shown(WidgetTester tester) => tester
    .widget<TerminalView>(find.byType(TerminalView))
    .terminal
    .buffer
    .getText();

Future<void> typeHostname(WidgetTester tester) async {
  tester.testTextInput.enterText('  hostname\n');
  await tester.pumpAndSettle();
}

Finder inBar(String text) =>
    find.descendant(of: find.byType(WorkspaceBar), matching: find.text(text));

void addServers() => backend.servers.addAll([
      {...savedServer(), 'sshKeyName': 'aws.pem'},
      {
        ...savedServer(),
        'id': 2,
        'name': 'Second',
        'host': '192.0.2.2',
        'sshKeyName': 'aws.pem',
      },
    ]);

/// The device's own back button.
Future<void> pressBack(WidgetTester tester) async {
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  setUp(resetFakes);

  for (final size in [const Size(1400, 1800), const Size(360, 740)]) {
    testWidgets('a terminal keeps running while using something else, at $size',
        (tester) async {
      useScreenSize(tester, size);
      addServers();
      await showSettled(tester, const ServerListScreen());
      expect(find.byType(WorkspaceBar), findsNothing);
      await tapAndSettle(tester, find.text('Connect').first);
      await typeHostname(tester);
      expect(shown(tester), contains('I am 192.0.2.1'));

      await tapAndSettle(tester, find.byTooltip('Back, and keep this open'));
      expect(find.byType(ServerListScreen), findsOneWidget);
      expect(find.byType(TerminalScreen), findsNothing);
      expect(ssh.openHosts, ['192.0.2.1']);

      await tester.ensureVisible(find.text('Files').first);
      await tapAndSettle(tester, find.text('Files').first);
      expect(find.byType(FileManagerScreen), findsOneWidget);
      ssh.connections.first.show('while hidden\r\n');
      await tester.pumpAndSettle();

      final button = find.ancestor(
          of: inBar('Terminal'), matching: find.byType(InkWell));
      expect(tester.getSize(button).height, 36, reason: 'easy to tap');
      await tapAndSettle(tester, inBar('Terminal'));
      expect(shown(tester), contains('while hidden'));
      // Typing works at once, without clicking the terminal.
      await typeHostname(tester);
      expect('I am 192.0.2.1'.allMatches(shown(tester)), hasLength(2));
      expect(ssh.openHosts, hasLength(2));

      await tapAndSettle(tester, find.byTooltip('Close tab'));
      await tapAndSettle(tester, find.widgetWithText(TextButton, 'Disconnect'));
      expect(inBar('Terminal'), findsNothing);
      expect(inBar('Files'), findsOneWidget);
      expect(ssh.openHosts, hasLength(1));
    });
  }

  testWidgets('keys typed elsewhere do not reach a hidden terminal',
      (tester) async {
    addServers();
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, find.text('Connect').first);
    await tapAndSettle(tester, inBar('Home'));
    ssh.typed = '';
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(tester.testTextInput.hasAnyClients, isFalse);
    expect(ssh.typed, isEmpty);
  });

  testWidgets('Connect shows the open tab of a server, or adds one',
      (tester) async {
    useScreenSize(tester, const Size(1400, 1000));
    addServers();
    await showSettled(tester, const ServerListScreen());
    for (final (button, connections) in [(0, 1), (1, 2), (0, 2)]) {
      await tapAndSettle(tester, find.text('Connect').at(button));
      expect(ssh.connections, hasLength(connections));
      await typeHostname(tester);
      expect(shown(tester), contains('I am 192.0.2.${button + 1}'));
      await tapAndSettle(tester, inBar('Home'));
    }
  });

  testWidgets('the menu returns to an open screen without asking again',
      (tester) async {
    useScreenSize(tester, const Size(1400, 1800));
    addServers();
    await showSettled(tester, const DashboardScreen());
    await tapAndSettle(tester, find.text('File Manager'));
    await tapAndSettle(tester, find.text('Café'));
    await tapAndSettle(tester, inBar('Home'));
    await tapAndSettle(tester, find.text('File Manager'));
    expect(find.byType(FileManagerScreen), findsOneWidget);
    expect(ssh.connections, hasLength(1));
  });

  testWidgets('the back button of a phone minimises, then leaves the list',
      (tester) async {
    addServers();
    await showSettled(tester, const DashboardScreen());
    Navigator.push(tester.element(find.byType(DashboardScreen)),
        MaterialPageRoute(builder: (_) => const ServerListScreen()));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('Connect').first);
    // A dialog of the terminal closes first.
    await tapAndSettle(tester, find.byTooltip('New tab'));
    await pressBack(tester);
    expect(find.text('Open a server in a new tab'), findsNothing);
    expect(find.byType(TerminalScreen), findsOneWidget);
    await pressBack(tester);
    expect(find.byType(ServerListScreen), findsOneWidget);
    expect(ssh.openHosts, hasLength(1));
    await pressBack(tester);
    expect(find.byType(ServerListScreen), findsNothing);
    expect(find.byType(DashboardScreen), findsOneWidget);
  });

  testWidgets('logging out asks first and closes everything', (tester) async {
    useScreenSize(tester, const Size(1400, 1800));
    addServers();
    await showSettled(tester, const ServerLoginScreen());
    await login(tester, 'right');
    await tapAndSettle(tester, find.text('File Manager'));
    await tapAndSettle(tester, find.text('Café'));
    await tapAndSettle(tester, inBar('Home'));
    await tapAndSettle(tester, find.text('Log out'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.openHosts, hasLength(1));
    await tapAndSettle(tester, find.text('Log out'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Log out'));
    expect(find.byType(ServerLoginScreen), findsOneWidget);
    expect(find.byType(WorkspaceBar), findsNothing);
    expect(ssh.openHosts, isEmpty);
  });
}
