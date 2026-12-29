import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:xterm/xterm.dart';

import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

import '../../support/test_app.dart';

final connect = find.text('Connect');

/// The terminal of the tab on screen.
Terminal terminal(WidgetTester tester) =>
    tester.widget<TerminalView>(find.byType(TerminalView)).terminal;

String shown(WidgetTester tester) => terminal(tester).buffer.getText();

/// Types as a keyboard does, into whatever has the focus.
Future<void> type(WidgetTester tester, String text) async {
  tester.testTextInput.enterText('  $text');
  await tester.pumpAndSettle();
}

Future<void> run(WidgetTester tester, String command) async {
  await type(tester, command);
  await tester.sendKeyEvent(LogicalKeyboardKey.enter);
  await tester.pumpAndSettle();
}

Map<String, dynamic> serverWithKey() =>
    {...savedServer(), 'sshKeyName': 'aws.pem'};

Future<void> openSavedServer(WidgetTester tester) async {
  backend.servers.add(serverWithKey());
  await showSettled(tester, const ServerListScreen());
  await tapAndSettle(tester, connect);
}

void main() {
  setUp(resetFakes);

  for (final size in [const Size(1200, 800), const Size(360, 740)]) {
    testWidgets('connects by hand and reports problems at $size',
        (tester) async {
      useScreenSize(tester, size);
      await showSettled(tester, const DashboardScreen());
      ProviderScope.containerOf(tester.element(find.byType(DashboardScreen)))
          .read(workspaceProvider.notifier)
          .open(WorkKind.terminal);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, connect);
      expect(find.text('Required'), findsOneWidget, reason: 'no host yet');
      await tester.enterText(field('Host / IP address'), '192.0.2.1');
      await tester.enterText(field('Port'), '2222');
      await tapAndSettle(tester, connect);
      expect(find.text('Choose a key file first.'), findsOneWidget);

      await tapAndSettle(tester, find.text('Choose key'));
      backend.planActive = false;
      await tapAndSettle(tester, connect);
      expect(find.textContaining('trial has ended'), findsOneWidget);
      expect(ssh.connections, isEmpty);
      backend.planActive = true;
      ssh.rejectKey = true;
      await tapAndSettle(tester, connect);
      expect(find.text('key rejected'), findsOneWidget);
      ssh.rejectKey = false;
      await tapAndSettle(tester, connect);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('key rejected'), findsNothing);
      expect(shown(tester), contains('SHA256:test'));
      expect(ssh.usedPort, 2222);
      // The server is told the size left once the form has gone.
      expect(ssh.connections.single.size,
          (terminal(tester).viewWidth, terminal(tester).viewHeight));

      await run(tester, 'hostname');
      expect(shown(tester), contains('I am 192.0.2.1'));

      await tapAndSettle(tester, find.byTooltip('Disconnect'));
      expect(find.text('Offline'), findsOneWidget);
      expect(find.textContaining('Disconnected from'), findsOneWidget);
      expect(shown(tester), contains('I am 192.0.2.1'), reason: 'kept');
      await tapAndSettle(tester, connect);
      await run(tester, 'hostname');
      expect('I am 192.0.2.1'.allMatches(shown(tester)), hasLength(2));
    });
  }

  testWidgets('keys reach the server as a terminal sends them',
      (tester) async {
    await openSavedServer(tester);
    ssh.typed = '';
    for (final key in [
      LogicalKeyboardKey.escape,
      LogicalKeyboardKey.tab,
      LogicalKeyboardKey.arrowUp,
      LogicalKeyboardKey.backspace,
    ]) {
      await tester.sendKeyEvent(key);
    }
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    for (final key in [
      LogicalKeyboardKey.keyC,
      LogicalKeyboardKey.keyA,
      LogicalKeyboardKey.keyV,
    ]) {
      await tester.sendKeyEvent(key);
    }
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(ssh.typed, '\x1b\t\x1b[A\x7f\x03\x01\x16');
  });

  testWidgets('phones have a row of terminal keys', (tester) async {
    useScreenSize(tester, const Size(360, 740));
    await openSavedServer(tester);
    ssh.typed = '';
    await tapAndSettle(tester, find.text('Esc'));
    await tapAndSettle(tester, find.text('Ctrl'));
    await type(tester, 'c');
    await type(tester, 'c');
    expect(ssh.typed, '\x1b\x03c');
  });

  testWidgets('computers have no key row', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    await openSavedServer(tester);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('Esc'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('full-screen programs are left when the connection drops',
      (tester) async {
    await openSavedServer(tester);
    ssh.connections.single.show('before\r\n\x1b[?1049h\x1b[2Jeditor');
    await tester.pumpAndSettle();
    expect(terminal(tester).isUsingAltBuffer, isTrue);
    ssh.connections.single.close();
    await tester.pumpAndSettle();
    expect(terminal(tester).isUsingAltBuffer, isFalse);
    expect(shown(tester), contains('before'));
  });

  testWidgets('output can be copied and cleared', (tester) async {
    await openSavedServer(tester);
    await run(tester, 'hostname');
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await tapAndSettle(tester, find.byTooltip('Copy output'));
    expect(copied, endsWith('I am 192.0.2.1'));

    ssh.typed = '';
    await tapAndSettle(tester, find.byTooltip('Clear output'));
    expect(ssh.typed, '\x0c');
    await tapAndSettle(tester, find.byTooltip('Disconnect'));
    await tapAndSettle(tester, find.byTooltip('Clear output'));
    expect(shown(tester).trim(), isEmpty);
  });

  testWidgets('saved server connects from the list with its stored key',
      (tester) async {
    backend.servers.add({...serverWithKey(), 'port': 2200});
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    expect(find.text('Connected'), findsOneWidget);
    expect(ssh.usedKey!.privateKey, 'stored key');
    expect(ssh.usedPort, 2200);

    await tapAndSettle(tester, find.byTooltip('Close tab'));
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Disconnect'));
    expect(find.byType(TerminalScreen, skipOffstage: false), findsNothing);
    expect(ssh.closed, isTrue);
  });

  testWidgets('saved server without a key asks for one', (tester) async {
    backend.servers.add(savedServer());
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    expect(ssh.usedKey, isNull);
    await tapAndSettle(tester, find.text('Choose key'));
    await tapAndSettle(tester, connect);
    expect(ssh.usedKey!.privateKey, 'test key');
  });

  testWidgets('changed server identity needs the user to accept it',
      (tester) async {
    ssh.changedFingerprint = 'SHA256:new';
    await openSavedServer(tester);
    expect(find.text('Server identity changed'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.usedKey, isNull);

    await tapAndSettle(tester, connect);
    await tapAndSettle(tester, find.text('Trust and connect'));
    expect(find.text('Connected'), findsOneWidget);
  });

  for (final size in [const Size(1200, 800), const Size(360, 740)]) {
    testWidgets('two servers stay connected in separate tabs at $size',
        (tester) async {
      useScreenSize(tester, size);
      backend.servers.addAll([
        serverWithKey(),
        {...serverWithKey(), 'id': 2, 'name': 'Second', 'host': '192.0.2.2'},
      ]);
      await showSettled(tester, const ServerListScreen());
      await tapAndSettle(tester, connect.first);
      await run(tester, 'hostname');

      await tapAndSettle(tester, find.byTooltip('New tab'));
      await tapAndSettle(tester, find.text('Second'));
      expect(ssh.openHosts, ['192.0.2.1', '192.0.2.2']);
      await run(tester, 'hostname');
      expect(shown(tester), contains('I am 192.0.2.2'));
      expect(shown(tester), isNot(contains('I am 192.0.2.1')));

      // Typing goes to the tab on screen, without another click.
      ssh.connections.first.show('while hidden\r\n');
      await tester.ensureVisible(find.text('Café'));
      await tapAndSettle(tester, find.text('Café'));
      expect(shown(tester), contains('while hidden'));
      await run(tester, 'hostname');
      expect('I am 192.0.2.1'.allMatches(shown(tester)), hasLength(2));

      final disconnect = find.widgetWithText(TextButton, 'Disconnect');
      await tapAndSettle(tester, find.byTooltip('Close tab').first);
      await tapAndSettle(tester, disconnect);
      expect(ssh.openHosts, ['192.0.2.2']);
      expect(shown(tester), contains('I am 192.0.2.2'));
      await tapAndSettle(tester, find.byTooltip('Close tab'));
      await tapAndSettle(tester, disconnect);
      expect(ssh.openHosts, isEmpty);
      expect(find.byType(TerminalScreen), findsNothing);
    });
  }

  testWidgets('new tab can use the same server again or details by hand',
      (tester) async {
    await openSavedServer(tester);
    await tapAndSettle(tester, find.byTooltip('New tab'));
    await tapAndSettle(tester, find.text('Café').last);
    expect(find.text('Café (2)'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Close tab').first);
    await tapAndSettle(tester, find.widgetWithText(TextButton, 'Disconnect'));
    await tapAndSettle(tester, find.byTooltip('New tab'));
    await tapAndSettle(tester, find.text('Café').last);
    expect(find.text('Café'), findsOneWidget, reason: 'names stay unique');
    expect(find.text('Café (2)'), findsOneWidget);

    backend.offline = true;
    await tapAndSettle(tester, find.byTooltip('New tab'));
    await tapAndSettle(tester, find.text('Another server'));
    expect(find.text('New connection'), findsOneWidget);
    expect(field('Host / IP address'), findsOneWidget);
    expect(ssh.openHosts, hasLength(2));
  });

  group('selecting with the mouse', () {
    String? clipboard;

    /// Middle of a character on the screen.
    Offset at(WidgetTester tester, int column, int line) {
      final render = tester
          .state<TerminalViewState>(find.byType(TerminalView))
          .renderTerminal;
      final row = terminal(tester).buffer.scrollBack + line;
      return render.localToGlobal(render.getOffset(CellOffset(column, row)) +
          render.cellSize.center(Offset.zero));
    }

    Future<void> drag(WidgetTester tester, Offset from, Offset to) async {
      final mouse =
          await tester.startGesture(from, kind: PointerDeviceKind.mouse);
      await mouse.moveTo(Offset.lerp(from, to, 0.5)!);
      await mouse.moveTo(to);
      await mouse.up();
      await tester.pumpAndSettle();
    }

    Future<void> rightClick(WidgetTester tester) async {
      await tester.tapAt(at(tester, 20, 5),
          buttons: kSecondaryButton, kind: PointerDeviceKind.mouse);
      await tester.pumpAndSettle();
    }

    bool isEnabled(WidgetTester tester, String label) => tester
        .widget<PopupMenuItem<dynamic>>(find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is PopupMenuItem)))
        .enabled;

    BufferRange? selection(WidgetTester tester) => tester
        .widget<TerminalView>(find.byType(TerminalView))
        .controller!
        .selection;

    Future<void> open(WidgetTester tester) async {
      clipboard = 'before';
      tester.binding.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
      });
      await openSavedServer(tester);
      ssh.connections.last.show('\x1b[2J\x1b[Hfirst line\r\nsecond line\r\n');
      await tester.pumpAndSettle();
      ssh.typed = '';
    }

    testWidgets('copies and pastes from the right-click menu', (tester) async {
      await open(tester);
      await rightClick(tester);
      expect(isEnabled(tester, 'Copy'), isFalse, reason: 'nothing selected');
      await tapAndSettle(tester, find.text('Select all'));
      await drag(tester, at(tester, 0, 1), at(tester, 5, 1));
      await rightClick(tester);
      expect(selection(tester), isNotNull, reason: 'kept by a right click');
      await tapAndSettle(tester, find.text('Copy'));
      expect(clipboard, 'second');

      await rightClick(tester);
      await tapAndSettle(tester, find.text('Paste'));
      expect(ssh.typed, 'second');
      expect(selection(tester), isNull);
      await type(tester, 'x');
      expect(ssh.typed, 'secondx', reason: 'the terminal has the keyboard');
    });

    testWidgets('a selection goes when its text is gone', (tester) async {
      await open(tester);
      await drag(tester, at(tester, 0, 0), at(tester, 4, 0));
      ssh.connections.last.show('more');
      await tester.pumpAndSettle();
      expect(selection(tester), isNotNull, reason: 'its text is still there');
      ssh.connections.last.show('\x1b[H\x1b[2J\x1b[3J\$ ');
      await tester.pumpAndSettle();
      expect(selection(tester), isNull);

      // Empty lines never replace what was copied before.
      await drag(tester, at(tester, 0, 7), at(tester, 30, 9));
      await rightClick(tester);
      expect(isEnabled(tester, 'Copy'), isFalse);
    });

    testWidgets('select all takes everything, also what has scrolled away',
        (tester) async {
      await open(tester);
      ssh.connections.last
          .show([for (var i = 0; i < 200; i++) 'line $i'].join('\r\n'));
      await tester.pumpAndSettle();
      await rightClick(tester);
      await tapAndSettle(tester, find.text('Select all'));
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(clipboard, allOf(contains('line 0\n'), endsWith('line 199')));
    });
  });
}
