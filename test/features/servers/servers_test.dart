import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(resetFakes);

  testWidgets('added server is saved and appears in the list', (tester) async {
    // Tall enough for the form's buttons to be on screen.
    useScreenSize(tester, const Size(1000, 1200));
    await showSettled(tester, const ServerListScreen());
    expect(find.textContaining('No servers yet'), findsOneWidget);
    await tapAndSettle(tester, find.text('Add Server'));

    Future<void> next() => tapAndSettle(tester, find.text('Next'));
    Future<void> save() => tapAndSettle(tester, find.text('Save server'));

    await next();
    await next();
    await save();
    expect(backend.servers, isEmpty, reason: 'required fields are missing');
    expect(find.text('Required field'), findsWidgets);

    await tester.enterText(field('Server Name *'), 'Staging');
    await tester.enterText(field('Host / IP Address *'), 'bad');
    await tester.enterText(field('Tags (Optional)'), 'web, , live');
    await next();
    await tapAndSettle(
        tester, find.byType(DropdownButtonFormField<String?>));
    await tapAndSettle(tester, find.text('AWS').last);
    await tester.enterText(field('Region (Optional)'), 'ap-south-1');
    await tester.enterText(field('Instance ID (Optional)'), 'i-0123');
    await next();
    await tapAndSettle(tester, find.text('Browse'));
    expect(find.text('test.pem'), findsOneWidget);

    ssh.unreadableKey = 'not a key';
    await save();
    expect(find.text('not a key'), findsOneWidget);
    expect(backend.servers, isEmpty);
    ssh.unreadableKey = null;

    backend.fieldErrors = {'host': 'must be a host name'};
    await save();
    expect(find.text('Next'), findsOneWidget, reason: 'back on step 1');
    backend.fieldErrors = null;
    ScaffoldMessenger.of(tester.element(find.byType(AddServerScreen)))
        .clearSnackBars();
    await tester.pumpAndSettle();
    await next();
    await next();
    await save();

    expect(find.byType(AddServerScreen), findsNothing);
    expect(find.text('Staging'), findsOneWidget);
    expect(find.text('AWS, ap-south-1, i-0123'), findsOneWidget);
    expect(find.text('test.pem (encrypted)'), findsOneWidget);
    expect(backend.lastKey, {'name': 'test.pem', 'privateKey': 'test key'});
    expect(backend.servers.single['tags'], ['web', 'live']);
    expect(backend.servers.single['port'], 22);
    expect(backend.servers.single['cloudProvider'], 'AWS');
  });

  testWidgets('connection test reports the result on a phone', (tester) async {
    useScreenSize(tester, const Size(360, 740));
    await showSettled(tester, const AddServerScreen());
    await tester.enterText(field('Host / IP Address *'), '192.0.2.1');
    for (var i = 0; i < 2; i++) {
      await tester.ensureVisible(find.text('Next'));
      await tapAndSettle(tester, find.text('Next'));
    }
    await tapAndSettle(tester, find.text('Test connection'));
    expect(find.textContaining('choose a key first'), findsOneWidget);

    await tapAndSettle(tester, find.text('Browse'));
    await tapAndSettle(tester, find.text('Test connection'));
    expect(find.text('Connection successful.'), findsOneWidget);
    expect(ssh.closed, isTrue);

    await tester.enterText(field('SSH Username *'), 'ubuntu');
    await tester.pumpAndSettle();
    expect(find.text('Connection successful.'), findsNothing);
  });

  testWidgets('server is removed only after confirmation', (tester) async {
    backend.servers.add(savedServer());
    await showSettled(tester, const ServerListScreen());
    await tapAndSettle(tester, find.byTooltip('Remove'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(backend.servers, hasLength(1));

    await tapAndSettle(tester, find.byTooltip('Remove'));
    await tapAndSettle(tester, find.text('Remove'));
    expect(backend.servers, isEmpty);
    expect(find.textContaining('No servers yet'), findsOneWidget);
  });

  testWidgets('unreachable backend is explained and can be retried',
      (tester) async {
    backend.offline = true;
    await showSettled(tester, const ServerListScreen());
    expect(find.textContaining("Can't reach the backend"), findsOneWidget);
    backend.offline = false;
    backend.servers.add(savedServer());
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.text('Café'), findsOneWidget);
  });
}
