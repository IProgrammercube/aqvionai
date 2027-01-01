import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view/connections_screen.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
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
      'sshKeyName': 'aws.pem',
    });
  });

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text).last);
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text(text).last);
  }

  Future<void> chooseServer(WidgetTester tester) async {
    await tapText(tester, 'Server');
    await tapAndSettle(tester, find.text('web-1').last);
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

      await chooseServer(tester);
      await tapText(tester, 'Configure Jenkins');
      expect(find.textContaining('Jenkins is not installed on web-1'),
          findsOneWidget);

      ssh.installer.installed['jenkins'] = ('2.580.3', 'jenkins');
      await tapText(tester, 'Configure Jenkins');
      expect(find.text('Set up Jenkins on web-1?'), findsOneWidget);
      expect(find.textContaining('•  Git'), findsOneWidget);
      expect(find.textContaining('•  JFrog'), findsNothing);
      await tapAndSettle(tester, find.text('Cancel'));
      expect(backend.releasedSecrets, isEmpty);
      expect(ssh.installer.scripts, isEmpty);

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
    await tapText(tester, 'https://gitlab.com/a/b.git, dev');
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

  testWidgets('several logins of one tool are kept apart', (tester) async {
    useScreenSize(tester, const Size(1248, 1400));
    await showSettled(tester, const ConnectionsScreen());
    await tapText(tester, 'Quay');
    Future<void> add(String name, String organisation) async {
      await tester.enterText(field('Name'), name);
      await tester.enterText(
          field('Organisation or username'), organisation);
      await tester.enterText(field('Robot account'), '$organisation+ci');
      await tester.enterText(field('Robot token'), 'token $organisation');
      await tapText(tester, 'Save');
      expect(find.text('$name is saved.'), findsOneWidget);
      await tapText(tester, 'All Quay logins');
    }

    await add('Company', 'co');
    await tapText(tester, 'Add another Quay login');
    await tester.enterText(field('Name'), 'company');
    await tapText(tester, 'Save');
    expect(find.text('Another login already has this name'), findsOneWidget);
    await add('Client A', 'clienta');
    expect(find.text('Company'), findsOneWidget);
    expect(find.text('clienta+ci, quay.io'), findsOneWidget);
    expect(backend.connectionSecrets, ['token co', 'token clienta']);

    // Changing one leaves the other as it is.
    await tapText(tester, 'Client A');
    await tester.enterText(field('Name'), 'Client B');
    await tapText(tester, 'Test connection');
    expect(backend.testedConnections.single['id'], 2);
    await tapText(tester, 'Save');
    await tapText(tester, 'All Quay logins');
    expect([for (final c in backend.connections.values) c['name']],
        ['Company', 'Client B']);

    // Jenkins gets those that are ticked, each with its own name.
    ssh.installer.installed['jenkins'] = ('2.580.3', 'jenkins');
    await tapText(tester, 'Configure Jenkins');
    expect(find.textContaining('In Jenkins: quay-client-b'), findsOneWidget);
    await chooseServer(tester);
    await tapText(tester, 'Configure Jenkins');
    await tester.tap(find.text('Set up Jenkins'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final sent = jsonDecode(LineSplitter.split(ssh.installer.scripts.single)
        .firstWhere((line) => line.startsWith('{"url"'))) as Map;
    expect([for (final login in sent['logins'] as List) login['id']],
        ['quay-company', 'quay-client-b']);
    expect(sent['variables'], {
      'QUAY_REGISTRY': 'quay.io',
      'QUAY_NAMESPACE': 'co',
      'QUAY_REGISTRY_CLIENT_B': 'quay.io',
      'QUAY_NAMESPACE_CLIENT_B': 'clienta',
    });
  });

  test('each login has its own name in Jenkins', () {
    SavedConnection login(int id, String name) => SavedConnection(
        id: id,
        kind: ConnectionKind.git,
        name: name,
        details: const {},
        hasSecret: true);
    final logins = [login(4, 'Git'), login(5, 'A b'), login(6, 'A-B'), login(7, '你')];
    expect([for (final l in logins) logins.jenkinsId(l)],
        ['git-login', 'git-a-b', 'git-a-b-6', 'git-7']);
  });

  testWidgets('a robot account of Quay is tested', (tester) async {
    useScreenSize(tester, const Size(1248, 900));
    await showSettled(tester, const ConnectionsScreen());
    await tapText(tester, 'Quay');
    await tapText(tester, 'Test connection');
    expect(backend.testedConnections, isEmpty, reason: 'fields are missing');
    await tester.enterText(field('Organisation or username'), 'my-company');
    await tester.enterText(field('Robot account'), 'my-company+jenkins');
    await tester.enterText(field('Robot token'), 'sample');
    await tapText(tester, 'Test connection');
    expect(find.text('Connected.'), findsOneWidget);
    expect(backend.testedConnections.single, {
      'details': {
        'address': 'quay.io',
        'organisation': 'my-company',
        'robot': 'my-company+jenkins',
      },
      'secret': 'sample',
    });
    expect(backend.connections, isEmpty, reason: 'testing saves nothing');
  });

  testWidgets('a failed start can be retried', (tester) async {
    backend.offline = true;
    await showSettled(tester, const ConnectionsScreen());
    expect(find.textContaining("Can't reach the backend"), findsOneWidget);
    backend.offline = false;
    await tapAndSettle(tester, find.text('Try again'));
    expect(find.text('Add Git'), findsOneWidget);
  });

  testWidgets('sets up Jenkins on the chosen server', (tester) async {
    useScreenSize(tester, const Size(1248, 1400));
    ssh.installer.installed['jenkins'] = ('2.580.3', 'jenkins');
    void save(String kind, Map<String, String> details, bool hasSecret) =>
        backend.connections[kind] = {
          'kind': kind,
          'details': details,
          'hasSecret': hasSecret,
        };
    save('GIT', {
      'provider': 'GitHub',
      'address': 'https://github.com/a/shop.git',
      'username': 'bot',
      'branch': 'dev',
    }, true);
    save('QUAY', {
      'address': 'quay.io',
      'organisation': 'a',
      'robot': 'a+jenkins',
    }, true);
    save('JENKINS', {
      'username': 'boss',
      'email': 'a@b.example',
      'port': '8081',
      'password': 'CREATE',
    }, false);
    await showSettled(tester, const ConnectionsScreen());
    await tapAndSettle(tester, find.text('Configure Jenkins').first);
    await chooseServer(tester);
    await tapText(tester, 'Configure Jenkins');
    final password = tester
        .widget<SelectableText>(find.descendant(
            of: find.byType(AlertDialog), matching: find.byType(SelectableText)))
        .data!;
    expect(password.length, 20);

    await tester.tap(find.text('Set up Jenkins'));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(backend.releasedSecrets, ['GIT', 'QUAY']);
    final script = ssh.installer.scripts.single;
    final sent = jsonDecode(LineSplitter.split(script)
        .firstWhere((line) => line.startsWith('{"url"'))) as Map;
    expect(sent['url'], 'http://10.0.0.1:8081/');
    expect(sent['user'], {
      'name': 'boss',
      'email': 'a@b.example',
      'password': password,
      'replace': false,
    });
    expect([for (final login in sent['logins'] as List) login['username']],
        ['bot', 'a+jenkins']);
    expect(sent['logins'][0]['secret'], 'secret of GIT');
    expect(sent['variables'], {'QUAY_REGISTRY': 'quay.io', 'QUAY_NAMESPACE': 'a'});
    expect(sent['job'], {
      'name': 'shop',
      'address': 'https://github.com/a/shop.git',
      'branch': 'dev',
      'login': 'git-login',
    });
    expect(find.text('Configuring Jenkins'), findsOneWidget);
    expect(find.text(password), findsNothing);

    ssh.installer.logs.last.write(
        '@@step 0\n@@step 1\n@@result First job|shop\n@@exit 0\n');
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.text('Jenkins is configured'), findsOneWidget);
    expect(find.textContaining('First job'), findsOneWidget);
  });

  for (final (isSaved, size) in const [
    (true, Size(1248, 1400)),
    (false, Size(320, 640)),
  ]) {
    testWidgets('the password is updated, saved in the app: $isSaved',
        (tester) async {
      useScreenSize(tester, size);
      ssh.installer.installed['jenkins'] = ('2.580.3', 'jenkins');
      await showSettled(tester, const ConnectionsScreen());
      await tester.ensureVisible(find.text('Configure Jenkins').first);
      await tapAndSettle(tester, find.text('Configure Jenkins').first);
      await chooseServer(tester);
      await tapText(tester, 'Update password');
      expect(find.text('Add the Jenkins user first'), findsOneWidget);

      backend.connections['JENKINS'] = {
        'kind': 'JENKINS',
        'details': {
          'username': 'boss',
          'email': 'a@b.example',
          'port': '8081',
          'password': isSaved ? 'OWN' : 'CREATE',
        },
        'hasSecret': isSaved,
      };
      await tester.pumpWidget(const SizedBox());
      await showSettled(tester, const ConnectionsScreen());
      await tester.ensureVisible(find.text('Configure Jenkins').first);
      await tapAndSettle(tester, find.text('Configure Jenkins').first);
      await chooseServer(tester);
      await tapText(tester, 'Update password');
      expect(find.text('New password for boss'), findsOneWidget);
      expect(tester.widget<TextFormField>(field('New password'))
          .controller!.text.length, 20);

      await tester.enterText(field('New password'), 'short');
      await tapText(tester, 'Update');
      expect(find.text('Use at least 8 characters'), findsOneWidget);
      expect(ssh.installer.scripts, isEmpty);

      await tester.enterText(field('New password'), 'long enough');
      await tester.tap(find.text('Update'));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(ssh.installer.scripts.single,
          contains('{"name":"boss","password":"long enough"}'));
      expect(ssh.installer.scripts.single, isNot(contains('createProject')));
      expect(backend.connectionSecrets, isSaved ? ['long enough'] : isEmpty);
      expect(backend.releasedSecrets, isEmpty);
      expect(find.text('Updating the Jenkins password'), findsOneWidget);
    });
  }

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
