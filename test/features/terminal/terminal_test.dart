import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  testWidgets('terminal connects, runs commands and remembers the directory',
      (tester) async {
    await showSettled(tester, const TerminalScreen());
    final input = find.widgetWithText(TextField, 'Enter command');
    Future<void> run(String command) async {
      await tester.enterText(input, command);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
    }

    await run('ls');
    expect(find.text('❌ Not connected'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('Choose key file'));
    ssh.rejectKey = true;
    await tapAndSettle(tester, find.byTooltip('Connect'));
    expect(find.textContaining('✅ Connected'), findsNothing);
    ssh.rejectKey = false;
    await tapAndSettle(tester, find.byTooltip('Connect'));
    expect(find.textContaining('✅ Connected'), findsOneWidget);

    await run('ls');
    await run("cd \"/srv/it's here\"");
    await run('cd-tool');
    expect(ssh.commands, [
      'cd ~ && ls',
      "cd ~ && cd \"/srv/it's here\" && pwd",
      r"cd '/srv/it'\''s here' && cd-tool",
    ]);
    expect(tester.widget<TextField>(input).controller!.text, isEmpty);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    expect(tester.widget<TextField>(input).controller!.text, startsWith('cd "'));

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(ssh.closed, isTrue);
  });
}
