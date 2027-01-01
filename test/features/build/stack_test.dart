import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/build/data/compose_file.dart';
import 'package:aqvionai/features/build/data/stack_analysis.dart';
import 'package:aqvionai/features/build/data/stack_scripts.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';

import '../../support/test_app.dart';
import 'build_screen_test.dart' show arrive, saveLogins, tapText;

final _server = savedServer()['name'] as String;

Future<void> openStack(WidgetTester tester,
    {Size size = const Size(1248, 1300)}) async {
  useScreenSize(tester, size);
  await showSettled(tester, const DashboardScreen());
  if (size.width < 900) {
    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
  }
  await tapText(tester, 'Docker');
  await tapText(tester, 'Multiple Services');
  await tapAndSettle(tester, find.text(_server).last);
}

Future<void> enter(WidgetTester tester, String label, String text) async {
  await tester.ensureVisible(field(label));
  await tester.enterText(field(label), text);
  await tester.pumpAndSettle();
}

Future<void> toImages(WidgetTester tester) async {
  await enter(tester, 'Project name', 'shop');
  await enter(tester, 'Name of service 1', 'login-service');
  await enter(tester, 'Name of service 2', 'registration-service');
  await tapText(tester, 'Git login');
  await tapAndSettle(tester, find.text('bot (Company)').last);
  await tapText(tester, 'Check the code');
  await tapText(tester, 'Continue');
}

Future<void> toRun(WidgetTester tester) async {
  await toImages(tester);
  await tapText(tester, 'Registry login');
  await tapAndSettle(tester, find.text('co+ci (Quay)').last);
  await tapText(tester, 'Continue');
}

/// Starts without server ports, which needs a yes.
Future<void> startWithoutPorts(WidgetTester tester) async {
  await tapText(tester, 'Build and push, then deploy');
  await startJob(tester, 'Deploy anyway');
}

Future<void> startJob(WidgetTester tester, String button) async {
  await tester.ensureVisible(find.text(button));
  await tester.tap(find.text(button));
  await arrive(tester);
}

/// The Compose files that a script writes.
List<String> composeFilesIn(String script) => [
      for (final match in RegExp(
              r"printf '%s' '([A-Za-z0-9+/=]+)' \| base64 -d > \S+compose.yaml")
          .allMatches(script))
        utf8.decode(base64.decode(match[1]!)),
    ];

const _source =
    (address: 'https://github.com/co/shop', branch: 'main', folder: '');

StackOrder order(List<StackService> services,
        {StackDatabase? database, bool isPublic = true}) =>
    StackOrder(
        name: 'shop',
        source: _source,
        commit: 'a',
        database: database,
        isPublic: isPublic,
        services: services);

void main() {
  setUp(() {
    resetFakes();
    saveLogins();
  });

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('leads from two services to a running group at $size',
        (tester) async {
      await openStack(tester, size: size);
      await tapText(tester, 'Check the code');
      expect(find.textContaining('Use small letters'), findsNWidgets(3));
      await enter(tester, 'Name of service 1', 'same');
      await enter(tester, 'Name of service 2', 'same');
      await tapText(tester, 'Check the code');
      expect(find.text('Each service needs its own name'), findsNWidgets(2));

      await toImages(tester);
      expect(ssh.stack.scripts.single,
          allOf(contains("look 'login-service' ''"), contains('co/Shop.git')));
      // Each has its own repository.
      await tapText(tester, 'Registry login');
      await tapAndSettle(tester, find.text('co+ci (Quay)').last);
      expect(find.text('quay.io/co/login-service'), findsOneWidget);
      expect(find.text('quay.io/co/registration-service'), findsOneWidget);
      await enter(tester, 'Repository of registration-service',
          'quay.io/co/login-service');
      await tapText(tester, 'Continue');
      expect(find.text('Each service needs its own repository'),
          findsNWidgets(2));
      await enter(tester, 'Repository of registration-service',
          'ghcr.io/co/registration-service');
      await tapText(tester, 'Continue');
      expect(find.text('All images must go to the same registry'),
          findsOneWidget);
      await enter(tester, 'Repository of registration-service',
          'https://quay.io/repository/co/registration');
      await tapText(tester, 'Continue');

      // Found in the code.
      expect(find.text('MySQL'), findsOneWidget);
      expect(find.text('users'), findsOneWidget);
      await enter(tester, 'Server port of login-service', '8087');
      await enter(tester, 'Server port of registration-service', '8087');
      await startJob(tester, 'Build and push, then deploy');
      expect(find.text('Each service needs its own port'), findsNWidgets(2));
      await enter(tester, 'Server port of registration-service', '8086');
      await enter(
          tester, 'Settings of login-service (optional)', "A=it's");
      await startJob(tester, 'Build and push, then deploy');
      expect(find.textContaining('is not possible here'), findsOneWidget);
      await enter(tester, 'Settings of login-service (optional)',
          r'MAIL_PASSWORD=pa$$ #1');
      expect(find.textContaining('REGISTRATION_PORT: "8086"'), findsOneWidget);
      expect(find.textContaining('pa\$\$'), findsOneWidget,
          reason: 'only in its own field');

      await startJob(tester, 'Build and push, then deploy');
      final script = ssh.stack.scripts.last;
      final [test, real] = composeFilesIn(script).sublist(0, 2);
      expect(test, isNot(contains('ports:')));
      expect(real, contains('image: quay.io/co/registration:1.0'));
      expect(real, contains('- "8087:8080"'));
      expect(real, isNot(contains('pa\$\$')));
      expect(script, contains(r"MAIL_PASSWORD='\''pa$$ #1'\''"));

      ssh.stack.log!.write('@@step 4\n'
          '@@result answer login-service|200\n'
          '@@result answer registration-service|503\n'
          '@@result open login-service|http://192.0.2.1:8087\n');
      await arrive(tester);
      expect(find.text('Building shop'), findsOneWidget);
      expect(find.text('login-service answers (HTTP 200)'), findsOneWidget);
      expect(find.textContaining('with an error (HTTP 503)'), findsOneWidget);
      ssh.stack.end(0);
      await arrive(tester);
      expect(find.text('shop runs'), findsOneWidget);
      await tapText(tester, 'Open');
      expect(openedPages, ['http://192.0.2.1:8087']);
      expect(find.textContaining('Do you want to deploy'), findsNothing);
    });
  }

  testWidgets('asks about deploying after the push, with the real ports',
      (tester) async {
    await openStack(tester);
    await toRun(tester);
    await enter(tester, 'Server port of login-service', '8087');
    await tapText(tester, 'Deploy them after pushing');
    await startJob(tester, 'Build and push');
    expect(composeFilesIn(ssh.stack.scripts.last), hasLength(1));
    ssh.stack.log!.write('@@step 4\n@@result port login-service|9090\n');
    ssh.stack.end(0);
    await arrive(tester);
    expect(find.text('shop is built and pushed'), findsOneWidget);
    await startJob(tester, 'Yes, deploy');
    final script = ssh.stack.scripts.last;
    expect(composeFilesIn(script).first, contains('"8087:9090"'));
    expect(script, isNot(contains('docker build')));
    expect(find.text('Deploying shop'), findsOneWidget);
  });

  testWidgets('does not build again what was pushed before a failure',
      (tester) async {
    await openStack(tester);
    await toRun(tester);
    await startWithoutPorts(tester);
    ssh.stack.log!.write('@@step 5\n@@result pushed login-service|1.0\n'
        '@@problem Create this repository\n');
    ssh.stack.end(41);
    await arrive(tester);
    expect(find.text('Create this repository'), findsOneWidget);
    await startJob(tester, 'Try again');
    final script = ssh.stack.scripts.last;
    expect(script, isNot(contains("build 'login-service'")));
    expect(script, contains("build 'registration-service'"));
    ssh.stack.end(42);
    await arrive(tester);
    await tapText(tester, 'Change the versions');
    expect(find.text('Version of login-service'), findsOneWidget);
  });

  testWidgets('shows, updates, stops and removes a group', (tester) async {
    ssh.stack.groups['shop'] = [
      'login-service|quay.io/co/login:1.0|running|Up 2 hours|0.0.0.0:8087->8080/tcp',
      'db|mysql:8.4|exited|Exited (1)|',
    ];
    await openStack(tester);
    expect(find.textContaining('1 of 2 run'), findsOneWidget);
    expect(find.textContaining('login-service 1.0, port 8087'), findsOneWidget);
    await tapText(tester, 'Stop');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Stop'));
    expect(ssh.stack.controlled.single, contains('compose.yaml" stop'));
    await tapText(tester, 'Remove');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));
    expect(ssh.stack.controlled.last, isNot(contains('down -v')));
    await tapText(tester, 'Remove');
    await tapText(tester, 'Delete its data too');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));
    expect(ssh.stack.controlled.last, contains('down -v'));

    await toImages(tester);
    // Filled in from the group.
    expect(find.text('quay.io/co/login'), findsOneWidget);
    await enter(tester, 'Repository of registration-service', 'quay.io/co/r');
    await tapText(tester, 'Continue');
    expect(
        tester
            .widget<TextFormField>(field('Server port of login-service'))
            .controller!
            .text,
        '8087');
    await startJob(tester, 'Build and push, then deploy');
    await tester.pumpAndSettle();
    expect(find.text('Update shop on $_server?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.stack.scripts, hasLength(1));
  });

  testWidgets('saves the Compose file to Git only after a question',
      (tester) async {
    await openStack(tester);
    await toRun(tester);
    await tapText(tester, 'Save it to Git');
    await tapText(tester, 'Cancel');
    expect(ssh.stack.scripts, hasLength(1));
    ssh.stack.refusal = 'This token may not write';
    await tapText(tester, 'Save it to Git');
    await tapText(tester, 'Save');
    expect(find.text('This token may not write'), findsOneWidget);
    ssh.stack.refusal = null;
    await tapText(tester, 'Save it to Git');
    await tapText(tester, 'Save');
    expect(ssh.stack.composeFile,
        allOf(contains('DB_PASSWORD=...'), contains('\nname: shop\n')));
    expect(find.text('The Compose file is in Git now.'), findsOneWidget);
    // It is there now, and the build expects the new commit.
    expect(find.text('Copy and change at GitHub'), findsOneWidget);
    await startWithoutPorts(tester);
    expect(ssh.stack.scripts.last, contains("= '${'b' * 40}'"));
  });

  testWidgets('the Compose file can be added at GitHub without a token',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    await openStack(tester, size: const Size(320, 640));
    await toRun(tester);
    await enter(tester, 'Settings of login-service (optional)', 'KEY=secret1');
    await enter(tester, 'Database password (optional)', 'Secret-password-2');
    // A wrong field far above is shown, so the button never just does nothing.
    await enter(tester, 'Server port of login-service', '99999');
    await tapText(tester, 'Copy and add at GitHub');
    expect(openedPages, isEmpty);
    expect(find.text('Enter a port from 1 to 65535').hitTestable(),
        findsOneWidget);
    await enter(tester, 'Server port of login-service', '8087');
    await tapText(tester, 'Copy and add at GitHub');
    expect(openedPages.last,
        'https://github.com/co/Shop/new/userservice?filename=docker-compose.yml');
    expect(copied, contains('image: quay.io/co/login-service:1.0'));
    expect(copied, isNot(anyOf(contains('secret1'), contains('password-2'))));
    expect(find.textContaining('start a pull request'), findsOneWidget);
  });

  testWidgets('shows where it runs, and adds server ports later',
      (tester) async {
    await openStack(tester, size: const Size(320, 640));
    await toRun(tester);
    // The buttons are the last thing on the page.
    final start = find.text('Build and push, then deploy');
    expect(tester.getTopLeft(start).dy,
        greaterThan(tester.getTopLeft(find.text('Commands that will run')).dy));
    await tapText(tester, 'Build and push, then deploy');
    expect(find.text('Deploy without a server port?'), findsOneWidget);
    await tapText(tester, 'Cancel');
    expect(ssh.stack.scripts, hasLength(1));
    await startWithoutPorts(tester);
    ssh.stack.groups['shop'] = [
      'login-service|quay.io/co/login-service:1.0|running|Up|8080/tcp',
      'db|mysql:8.4|running|Up|3306/tcp',
    ];
    ssh.stack.end(0);
    await arrive(tester);
    expect(find.text('Deployed on $_server'), findsOneWidget);
    expect(find.text('login-service: has no server port'), findsOneWidget);
    expect(find.text('db: only for your services'), findsOneWidget);

    await tapText(tester, 'Enter server ports');
    await enter(tester, 'Server port of login-service', '8087');
    await tapText(tester, 'Deploy');
    await startJob(tester, 'Update');
    final script = ssh.stack.scripts.last;
    expect(script, isNot(contains('docker build')));
    expect(composeFilesIn(script).join(), contains('"8087:8080"'));
    ssh.stack.groups['shop'] = [
      'login-service|quay.io/co/login-service:1.0|running|Up|0.0.0.0:8087->8080/tcp',
      'other|quay.io/co/other:1.0|running|Up|127.0.0.1:8090->8080/tcp',
    ];
    ssh.stack.log!.write('@@step 1\n'
        '@@result open login-service|http://192.0.2.1:8087\n');
    ssh.stack.end(0);
    await arrive(tester);
    await tapText(tester, 'Open');
    expect(openedPages, ['http://192.0.2.1:8087']);

    // Also later, from the list of groups.
    await tapText(tester, 'Build new versions');
    await tapText(tester, 'Open');
    expect(openedPages.last, 'http://${savedServer()['host']}:8087');
    expect(find.text('Open'), findsOneWidget);
  });

  testWidgets('says what is missing, and goes on with a running job',
      (tester) async {
    ssh.stack.issue = 'composeMissing';
    await openStack(tester);
    expect(find.text('Docker Compose is not installed'), findsOneWidget);
    ssh.stack
      ..issue = null
      ..isWorking = true
      ..about = 'shop|build|deploy|One|Two';
    await tester.tap(find.text('Check again'));
    await arrive(tester);
    expect(find.text('Building shop'), findsOneWidget);
    ssh.stack.end(1);
    await arrive(tester);
    expect(find.text('shop was not deployed'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
  });

  test('knows what a service needs', () {
    CheckedService look(Map<String, String> contents) => analyseService(
        (name: 'a', folder: 'a'), contents.keys.toList(), contents);
    final node = look({
      'package.json': '{"dependencies":{"pg":"1","ioredis":"5"}}',
      '.env.example': 'USERS_URL=\nSECRET=x\n',
    });
    expect((node.database, node.needsRedis, node.isSpring),
        (StackDatabase.postgres, true, false));
    expect(node.variables, {'USERS_URL', 'SECRET'});
    expect(look({'requirements.txt': 'flask\nPyMySQL==1\n'}).database,
        StackDatabase.mysql);
    expect(look({'index.html': ''}).database, isNull);
    final part = look({
      'pom.xml': '<parent><artifactId>shop</artifactId></parent>',
      'src/main/resources/application.yml': 'url: jdbc:mariadb://h:3306/Shop?x=1',
    });
    expect(part.databaseName, 'shop');
    expect(part.findings.map((f) => f.text).join(), contains('larger Maven'));
  });

  test('writes the Compose file without passwords', () {
    const users = StackService(
        name: 'user-service', folder: 'u', image: 'q.io/c/u', version: '1',
        port: 5000, usesDatabase: true, usesRedis: true);
    const web = StackService(
        name: 'web', folder: 'w', image: 'q.io/c/w', version: '1',
        port: 80, serverPort: 8080,
        variables: {'USER_URL', 'USER_SERVICE_HOST', 'USER_SERVICE_PORT'},
        settings: ['USER_URL=http://other']);
    final group =
        order([users, web], database: StackDatabase.postgres, isPublic: false);
    final file = composeFile(group);
    expect(file, contains(
        r'DATABASE_URL: "postgresql://app:${DB_PASSWORD}@db:5432/app"'));
    expect(file, contains('"127.0.0.1:8080:80"'));
    expect(file, contains('image: redis:8'));
    // The user's own value counts.
    expect(environmentOf(web, group),
        {'USER_SERVICE_HOST': 'user-service', 'USER_SERVICE_PORT': '5000'});
    final plain = composeFile(order([web, web]));
    expect(plain, isNot(contains('volumes:')));
  });

  test('never shows a secret in the commands', () {
    final text = stackScript(
        order(const [
          StackService(name: 'a', folder: 'a', image: 'quay.io/c/a', version: '1'),
        ]),
        'h',
        (username: 'u', secret: 'git-secret'),
        (username: 'bot', secret: 'quay-secret')).text;
    final told = text.split('\n').where((line) => line.contains('@@command'));
    expect(told, isNotEmpty);
    expect(told.join(), isNot(contains('-secret')));
  });
}
