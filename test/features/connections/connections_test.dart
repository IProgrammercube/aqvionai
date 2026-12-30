import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view/connections_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';

import '../../support/test_app.dart';

void main() {
  setUp(() {
    resetFakes();
    backend.servers.add({
      'id': 1,
      'name': 'web-1',
      'host': '10.0.0.1',
      'port': 22,
      'username': 'ubuntu',
    });
  });

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text(text).last);
  }

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('added connections are offered for Jenkins at $size',
        (tester) async {
      useScreenSize(tester, size);
      await showSettled(tester, const ConnectionsScreen());

      await tapText(tester, 'Save');
      expect(find.text('Fill in this field'), findsNWidgets(3));

      await tester.enterText(field('Repository address'),
          'https://github.com/my-company/shop.git');
      await tester.enterText(field('Username'), 'build-bot');
      await tester.enterText(field('Access token'), 'sample');
      await tapText(tester, 'Save');
      expect(find.text('Git is saved.'), findsOneWidget);
      expect(find.text('sample'), findsNothing, reason: 'cleared once saved');
      expect(backend.connectionSecrets, ['sample']);

      await tester.ensureVisible(find.text('Configure Jenkins').first);
      await tester.pumpAndSettle();
      await tapAndSettle(tester, find.text('Configure Jenkins').first);
      expect(find.text('Not added yet'), findsNWidgets(4));
      await tapText(tester, 'Configure Jenkins');
      expect(find.text('Choose a server first'), findsOneWidget);

      await tapText(tester, 'Server');
      await tapAndSettle(tester, find.text('web-1').last);
      await tapText(tester, 'Configure Jenkins');
      expect(find.textContaining('Nothing was sent to web-1'), findsOneWidget);
      expect(find.textContaining('•  Git'), findsOneWidget);
      expect(find.textContaining('•  JFrog'), findsNothing);
      await tapAndSettle(tester, find.text('OK'));

      // What was typed is still there.
      await tester.ensureVisible(find.text('Edit'));
      await tapAndSettle(tester, find.text('Edit'));
      expect(find.text('build-bot'), findsOneWidget);
    });
  }

  testWidgets('a saved login is tested, changed and removed', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    backend.connections['GIT'] = {
      'kind': 'GIT',
      'details': {
        'provider': 'GitLab',
        'address': 'https://gitlab.com/a/b.git',
        'username': 'bot',
        'branch': 'dev',
      },
      'hasSecret': true,
    };
    await showSettled(tester, const ConnectionsScreen());
    expect(find.text('https://gitlab.com/a/b.git'), findsOneWidget);
    expect(find.text('GitLab'), findsOneWidget);

    await tapText(tester, 'Test connection');
    expect(find.text('Connected.'), findsOneWidget);
    expect(backend.testedConnections.single['secret'], isNull);
    expect(backend.connectionSecrets, isEmpty, reason: 'testing saves nothing');

    // An old result must not stay next to changed details.
    await tester.enterText(field('Branch'), 'main');
    await tester.pumpAndSettle();
    expect(find.text('Connected.'), findsNothing);
    backend.connectionTest = {'ok': false, 'message': 'Not accepted.'};
    await tester.enterText(field('Access token'), 'new');
    await tapText(tester, 'Test connection');
    expect(find.text('Not accepted.'), findsOneWidget);
    expect(backend.testedConnections.last['secret'], 'new');
    expect(find.text('new'), findsOneWidget, reason: 'can be corrected');

    backend.connectionProblem = 'Your free trial has ended.';
    await tapText(tester, 'Save');
    expect(find.text('Your free trial has ended.'), findsOneWidget);
    backend.connectionProblem = null;
    await tapText(tester, 'Save');
    expect((backend.connections['GIT']!['details'] as Map)['branch'], 'main');

    await tapText(tester, 'Remove');
    await tapAndSettle(tester, find.text('Remove').last);
    expect(find.text('Git is removed.'), findsOneWidget);
    expect(backend.connections, isEmpty);
    expect(find.text('bot'), findsNothing);
    expect(find.text('Add Git'), findsOneWidget);
  });

  testWidgets('a failed start can be retried', (tester) async {
    backend.offline = true;
    await showSettled(tester, const ConnectionsScreen());
    expect(find.textContaining("Can't reach the backend"), findsOneWidget);
    backend.offline = false;
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.text('Add Git'), findsOneWidget);
  });

  testWidgets('the password of Jenkins is asked for only when chosen',
      (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    await showSettled(tester, const ConnectionsScreen());
    await tapText(tester, 'Jenkins user');
    expect(field('Password'), findsNothing);
    await tapText(tester, 'Create a strong one for me');
    await tapAndSettle(tester, find.text('I choose my own').last);
    expect(field('Password'), findsOneWidget);
  });

  test('fields are checked', () {
    String? check(ConnectionKind kind, String label, String value) =>
        kind.fields.firstWhere((f) => f.label == label).check!(value);
    const git = ConnectionKind.git;
    const address = 'Repository address';
    expect(check(git, address, 'https://github.com/a/b.git'), isNull);
    expect(check(git, address, 'git@github.com:a/b.git'), isNotNull,
        reason: 'a token does not work with SSH');
    expect(check(git, address, 'https://me:token@github.com/a'), isNotNull);
    const jfrog = ConnectionKind.jfrog;
    expect(check(jfrog, 'JFrog address', 'https://a.jfrog.io'), isNull);
    expect(check(jfrog, 'JFrog address', 'http://a.jfrog.io'), isNotNull);
    const quay = ConnectionKind.quay;
    expect(check(quay, 'Robot account', 'company+jenkins'), isNull);
    expect(check(quay, 'Robot account', 'company'), isNotNull);
    const jenkins = ConnectionKind.jenkins;
    expect(check(jenkins, 'Port', '8080'), isNull);
    expect(check(jenkins, 'Port', '70000'), isNotNull);
    expect(check(jenkins, 'Email', 'a@b.example'), isNull);
    expect(check(jenkins, 'Email', 'a'), isNotNull);
  });

  for (final (role, opens) in [('ADMIN', true), ('READ_WRITE_USER', false)]) {
    testWidgets('the menu opens it for $role: $opens', (tester) async {
      useScreenSize(tester, const Size(1248, 900));
      backend.account = {
        'plan': 'ENTERPRISE',
        'company': 'My Company',
        'role': role,
      };
      await showSettled(tester, const DashboardScreen());
      await tester.scrollUntilVisible(find.text('Jenkins & Connections'), 200,
          scrollable: find.byType(Scrollable).first);
      await tapAndSettle(tester, find.text('Jenkins & Connections'));
      expect(find.byType(ConnectionsScreen),
          opens ? findsOneWidget : findsNothing);
      expect(find.textContaining('is for admins and sub-admins'),
          opens ? findsNothing : findsOneWidget);
    });
  }
}
