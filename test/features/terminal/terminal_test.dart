import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';
import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';

import '../../support/test_app.dart';

final input = find.widgetWithText(TextField, 'Enter command');
final connect = find.text('Connect');

Future<void> run(WidgetTester tester, String command) async {
  await tester.enterText(input, command);
  await tester.testTextInput.receiveAction(TextInputAction.done);
  await tester.pumpAndSettle();
}

void main() {
  setUp(resetFakes);

  for (final size in [const Size(1200, 800), const Size(360, 740)]) {
    testWidgets('connects, runs commands and remembers the directory at $size',
        (tester) async {
      useScreenSize(tester, size);
      await showSettled(tester, const TerminalScreen());
      await tapAndSettle(tester, connect);
      expect(find.text('Required'), findsOneWidget, reason: 'no host yet');
      await tester.enterText(field('Host / IP address'), '192.0.2.1');
      await tester.enterText(field('Port'), '2222');
      await tapAndSettle(tester, connect);
      expect(find.text('Choose a key file first.'), findsOneWidget);

      await tapAndSettle(tester, find.text('Choose key'));
      ssh.rejectKey = true;
      await tapAndSettle(tester, connect);
      expect(find.text('key rejected'), findsOneWidget);
      expect(input, findsNothing);
      ssh.rejectKey = false;
      await tapAndSettle(tester, connect);
      expect(find.text('Connected to ec2-user@192.0.2.1'), findsOneWidget);
      expect(find.textContaining('SHA256:test'), findsOneWidget);
      expect(ssh.usedPort, 2222);

      await run(tester, 'ls');
      expect(find.text('some output'), findsOneWidget);
      await run(tester, "cd \"/srv/it's here\"");
      await run(tester, 'cd-tool');
      expect(ssh.commands, [
        'cd ~ && ls',
        "cd ~ && cd \"/srv/it's here\" && pwd",
        r"cd '/srv/it'\''s here' && cd-tool",
      ]);
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      expect(
          tester.widget<TextField>(input).controller!.text, startsWith('cd "'));

      await tapAndSettle(tester, find.byTooltip('Disconnect'));
      expect(ssh.closed, isTrue);
      expect(find.text('Offline'), findsOneWidget);
      expect(input, findsNothing);
    });
  }

  testWidgets('saved server connects from the list with its stored key',
      (tester) async {
    backend.servers.add(
        {...savedServer(), 'port': 2200, 'sshKeyName': 'aws.pem'});
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    expect(find.text('Connected to ubuntu@192.0.2.1'), findsOneWidget);
    expect(ssh.usedKey!.privateKey, 'stored key');
    expect(ssh.usedPort, 2200);

    await tapAndSettle(tester, find.byType(BackButton));
    expect(ssh.closed, isTrue);
  });

  testWidgets('saved server without a key asks for one', (tester) async {
    backend.servers.add(savedServer());
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    expect(find.text('Choose key'), findsOneWidget);
    expect(ssh.usedKey, isNull);
    await tapAndSettle(tester, find.text('Choose key'));
    await tapAndSettle(tester, connect);
    expect(ssh.usedKey!.privateKey, 'test key');
  });

  testWidgets('changed server identity needs the user to accept it',
      (tester) async {
    backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
    ssh.changedFingerprint = 'SHA256:new';
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    expect(find.text('Server identity changed'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.usedKey, isNull);

    await tapAndSettle(tester, connect);
    await tapAndSettle(tester, find.text('Trust and connect'));
    expect(find.text('Connected to ubuntu@192.0.2.1'), findsOneWidget);
  });

  testWidgets('a running command can be stopped', (tester) async {
    backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, connect);
    ssh.keepRunning = true;
    await tester.enterText(input, 'tail -f log');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    await tester.tap(find.byTooltip('Stop command (Ctrl+C)'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Run command'), findsOneWidget);
  });

  test('ll runs as ls -l, but only as a whole command', () async {
    final container = ProviderContainer(
        overrides: [sshServiceProvider.overrideWithValue(ssh)]);
    addTearDown(container.dispose);
    container.listen(terminalViewModelProvider, (_, _) {});
    final terminal = container.read(terminalViewModelProvider.notifier);
    await terminal.pickKeyFile();
    await terminal.connect(host: '192.0.2.1', port: 22, username: 'ubuntu');
    for (final command in ['ll', 'll /var', 'llama']) {
      await terminal.execute(command);
    }
    expect(ssh.commands,
        ['cd ~ && ls -l', 'cd ~ && ls -l /var', 'cd ~ && llama']);
  });
}
