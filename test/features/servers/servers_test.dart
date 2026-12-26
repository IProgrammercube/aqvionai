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

    Future<void> finish() async {
      await tapAndSettle(tester, find.text('Next →'));
      await tapAndSettle(tester, find.text('Next →'));
      await tapAndSettle(tester, find.text('Finish'));
    }

    await finish();
    expect(backend.servers, isEmpty, reason: 'required fields are missing');
    expect(find.text('Required field'), findsWidgets);

    await tester.enterText(field('Server Name *'), 'Staging');
    await tester.enterText(field('Host / IP Address *'), 'bad');
    await tester.enterText(field('Tags (Optional)'), 'web, , live');
    backend.fieldErrors = {'host': 'must be a host name'};
    await finish();
    expect(find.text('host: must be a host name'), findsOneWidget);
    expect(find.text('Next →'), findsOneWidget, reason: 'back on step 1');

    ScaffoldMessenger.of(tester.element(find.byType(AddServerScreen)))
        .clearSnackBars();
    await tester.pumpAndSettle();
    backend.fieldErrors = null;
    await finish();
    expect(find.byType(AddServerScreen), findsNothing);
    expect(find.text('Staging'), findsOneWidget);
    expect(backend.servers.single['tags'], ['web', 'live']);
    expect(backend.servers.single['port'], 22);
    expect(backend.servers.single.keys.toSet(), {
      'id', 'name', 'host', 'port', 'username', 'group', 'description', 'tags',
    });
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
