import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/data/server_docker.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/view/container_log_screen.dart';
import 'package:aqvionai/features/installer/view/installer_screen.dart';

import '../../support/fake_docker.dart';
import '../../support/test_app.dart';

const _wide = Size(1400, 1400);

Future<ServerDocker> connected() async => ServerDocker(await ssh.connect(
    host: 'h',
    username: 'ec2-user',
    key: const SshKeyFile(name: 'k', privateKey: 'k')));

Future<void> openDocker(WidgetTester tester, {Size size = _wide}) async {
  useScreenSize(tester, size);
  backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
  await showSettled(tester, const DashboardScreen());
  if (size.width < 900) {
    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
  }
  await tester.ensureVisible(find.text('Docker').last);
  await tapAndSettle(tester, find.text('Docker').last);
  await tapAndSettle(tester, find.text('Simple Deploy'));
  await tapAndSettle(tester, find.text(savedServer()['name'] as String).last);
}

Finder inCard(String container, String text) => find.descendant(
    of: find.byKey(ValueKey(container)), matching: find.text(text));

Future<void> press(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tapAndSettle(tester, finder);
}

/// Lets output arrive and be drawn.
Future<void> arrive(WidgetTester tester) async {
  await tester.pump();
  // Closing a stream takes real time, not the test's.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

Future<void> fillForm(WidgetTester tester) async {
  await tester.enterText(field('Name'), 'web');
  await tester.enterText(field('Image'), 'quay.io/co/web');
  await tester.enterText(field('Version'), '1.4');
  await tester.enterText(field('Server port'), '8090');
}

void main() {
  setUp(resetFakes);

  test('reads the containers, those with problems first', () async {
    final reading = await (await connected()).read();
    expect([for (final c in reading.containers) '${c.name} ${c.state.name}'],
        ['worker restarting', 'db failed', 'old stopped', 'shop running']);
    final byName = {for (final c in reading.containers) c.name: c};
    final shop = byName['shop']!;
    expect((shop.image, shop.version), ('quay.io/co/shop', '1.0'));
    expect(shop.ports, ['8081']);
    expect((shop.cpu, shop.memory), ('1.25%', '180MiB'));
    expect(shop.age!.inMinutes, 119);
    expect(shop.publishing!.port, 8081);
    expect(byName['db']!.version, 'latest');
    expect(byName['db']!.problem, contains('code 1'));
    expect(byName['db']!.lastLine, 'Access denied: no password');
    expect(byName['old']!.lastLine, isNull, reason: 'it was stopped');
    expect(byName['old']!.problem, isNull);
    expect(byName['old']!.age!.inMinutes, 29);
    expect(byName['old']!.publishing, isNull);
    expect(reading.images, 4);
  });

  test('says so if the containers can\'t be read', () async {
    ssh.docker.readError = 'template error';
    await expectLater(
        (await connected()).read(),
        throwsA(isA<SshException>()
            .having((e) => e.message, 'message', contains('template error'))));
  });

  test('explains why a container does not work', () async {
    ssh.docker.containers
      ..clear()
      ..addAll([
        FakeDocker.container('a', 'x', status: 'exited', code: 137, memory: true),
        FakeDocker.container('b', 'x',
            status: 'created', code: 128, error: 'Bind: address already in use'),
        FakeDocker.container('c', 'x', health: 'unhealthy'),
        FakeDocker.container('d', 'localhost:5000/x@sha256:12', health: 'healthy'),
      ]);
    final list = (await (await connected()).read()).containers;
    final byName = {for (final c in list) c.name: c};
    expect(byName['a']!.problem, 'It ran out of memory.');
    expect(byName['b']!.problem, contains('port'));
    expect(byName['c']!.state, ContainerState.unhealthy);
    expect(byName['d']!.state, ContainerState.running);
    expect(byName['d']!.image, 'localhost:5000/x');
  });

  test('checks what the user types', () {
    for (final image in ['nginx', 'quay.io/co/shop', 'reg:5000/a/b']) {
      expect(imageProblem(image), isNull, reason: image);
    }
    for (final image in ['nginx:1', 'a b', 'a;b', 'x/A']) {
      expect(imageProblem(image), isNotNull, reason: image);
    }
    for (final (typed, image) in [
      ('https://quay.io/repository/co/shop?tab=tags', 'quay.io/co/shop'),
      ('quay.io/repository/co/shop/', 'quay.io/co/shop'),
      ('https://hub.docker.com/_/nginx', 'nginx'),
      ('https://hub.docker.com/r/co/shop', 'co/shop'),
      ('quay.io/co/shop', 'quay.io/co/shop'),
    ]) {
      expect(cleanImage(typed), image);
      expect(imageProblem(typed), isNull);
    }
    expect(registryOf('nginx'), 'docker.io');
    expect(registryOf('company/shop'), 'docker.io');
    expect(registryOf('quay.io/co/shop'), 'quay.io');
    expect(portProblem('65536'), isNotNull);
    expect(portProblem('+80'), isNotNull);
    expect(containerNameProblem('-x'), isNotNull);
    expect(dataFolderProblem('/var/lib/mysql'), isNull);
    expect(dataFolderProblem('/data:ro'), isNotNull);
    expect(settingsProblem('A=1\n\nB=x y=z'), isNull);
    expect(settingsProblem('secret value'), isNot(contains('secret')));
    const publishing =
        (port: 1, containerPort: 2, isPublic: false, dataFolder: '/d');
    expect(decodePublishing(encodePublishing(publishing)), publishing);
  });

  testWidgets('shows what runs and what does not', (tester) async {
    await openDocker(tester);
    expect(find.text('Not working'), findsNWidgets(2));
    expect(inCard('shop', 'quay.io/co/shop · version 1.0 · port 8081'), findsOneWidget);
    expect(inCard('worker', 'Restarting'), findsOneWidget);
    expect(find.text('1.9 GB'), findsOneWidget);
    expect(inCard('shop', 'Update'), findsOneWidget);
    expect(inCard('shop', 'Remove'), findsNothing);
    expect(inCard('db', 'Update'), findsNothing,
        reason: 'the app did not start it, so it does not know its options');
  });

  testWidgets('asks before stopping and removing', (tester) async {
    await openDocker(tester);
    await press(tester, inCard('shop', 'Stop'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.docker.controlled, isEmpty);
    await press(tester, inCard('shop', 'Stop'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Stop'));
    expect(find.text('shop was stopped.'), findsOneWidget);
    await press(tester, inCard('old', 'Remove'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Remove'));
    expect(ssh.docker.controlled, ['stop shop', 'rm old']);
    expect(find.byKey(const ValueKey('old')), findsNothing);

    ssh.docker.refusal = 'port is already allocated';
    await press(tester, inCard('db', 'Start'));
    expect(find.text('Docker says: port is already allocated'), findsOneWidget);
  });

  testWidgets('shows the log of a container', (tester) async {
    await openDocker(tester);
    await press(tester, inCard('db', 'See why'));
    expect(find.byType(ContainerLogScreen), findsOneWidget);
    final log = ssh.docker.log!;
    expect(log.command, contains('id-db'));
    log.write('ready\nno password set\n');
    await arrive(tester);
    expect(find.text('no password set'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'READY');
    await tester.pumpAndSettle();
    expect(find.text('no password set'), findsNothing);
    log.end();
    await arrive(tester);
    expect(find.text('Read again'), findsOneWidget);
    Navigator.pop(tester.element(find.byType(ContainerLogScreen)));
    await tester.pumpAndSettle();
    expect(log.stopped, isTrue);
  });

  testWidgets('deploys with the saved login and shows the address',
      (tester) async {
    backend.connections['QUAY'] = {
      'kind': 'QUAY',
      'details': {'address': 'quay.io', 'organisation': 'co', 'robot': 'co+bot'},
      'hasSecret': true,
    };
    await openDocker(tester);
    await press(tester, find.widgetWithText(FilledButton, 'Deploy'));
    expect(find.text('Enter a port from 1 to 65535'), findsOneWidget);
    expect(ssh.docker.scripts, isEmpty);

    await fillForm(tester);
    await tester.enterText(field('Image'), 'quay.io/repository/co/web');
    await press(tester, find.widgetWithText(FilledButton, 'Deploy'));
    final script = ssh.docker.scripts.single;
    expect(script, contains("image='quay.io/co/web:1.4'"));
    expect(script, contains(r'-p $port:80'));
    expect(script, contains("--username 'co+bot' --password-stdin 'quay.io'"));
    expect(backend.releasedSecrets, ['QUAY']);
    expect(find.text('Deploying web'), findsOneWidget);

    ssh.docker.log!.write('@@step 0\nDocker 29\n@@step 1\nPulled\n'
        '@@result Open it in your browser|http://203.0.113.10:8090\n');
    ssh.docker.end(0);
    await arrive(tester);
    expect(find.text('web runs'), findsOneWidget);
    await press(tester, find.text('Open'));
    expect(openedPages, ['http://203.0.113.10:8090']);
    await press(tester, find.byTooltip('Close'));
    expect(find.text('web runs'), findsNothing);
  });

  testWidgets('updates a container, and says why it did not work',
      (tester) async {
    await openDocker(tester);
    await press(tester, inCard('shop', 'Update'));
    await tester.enterText(field('Version').last, '1.1');
    await tapAndSettle(
        tester, find.text('Other computers can reach the port').last);
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Update'));
    final script = ssh.docker.scripts.single;
    expect(script, contains("image='quay.io/co/shop:1.1'"));
    expect(script, contains(r'-p 127.0.0.1:$port:80'));
    expect(script, contains(r'docker rename "$name" "$old"'));
    expect(script, isNot(contains('END_OF_SETTINGS')),
        reason: 'the settings from the first time stay');
    ssh.docker.log!.write('@@step 3\n@@problem It ends at once.\n');
    ssh.docker.end(1);
    await arrive(tester);
    expect(find.text('shop was not updated'), findsOneWidget);
    expect(find.text('It ends at once.'), findsOneWidget);
  });

  testWidgets('follows a deployment again after a lost connection',
      (tester) async {
    await openDocker(tester);
    await fillForm(tester);
    await press(tester, find.widgetWithText(FilledButton, 'Deploy'));
    ssh.connections.last.close();
    ssh.docker.log!.end();
    await arrive(tester);
    expect(find.text('Reconnect to see how it went.'), findsOneWidget);
    await press(tester, find.text('Reconnect'));
    ssh.docker.log!.write('@@step 3\n');
    ssh.docker.end(0);
    await arrive(tester);
    expect(find.text('web runs'), findsOneWidget);
  });

  testWidgets('leads to the installer without Docker', (tester) async {
    ssh.docker.issue = 'missing';
    await openDocker(tester);
    expect(find.text('Docker is not installed'), findsOneWidget);
    await press(tester, find.text('Open Package Installer'));
    expect(find.byType(InstallerScreen), findsOneWidget);
  });

  testWidgets('on a phone, the form opens from a button', (tester) async {
    await openDocker(tester, size: const Size(360, 760));
    expect(field('Image'), findsNothing);
    await press(tester, find.widgetWithText(FilledButton, 'Deploy'));
    await fillForm(tester);
    await press(tester, find.text('More options'));
    await tester.enterText(field('Settings, one per line'), "PW=it's");
    await press(tester, find.widgetWithText(FilledButton, 'Deploy').last);
    expect(ssh.docker.scripts.single, contains("PW=it's"));
    expect(field('Image'), findsNothing);
    expect(find.text('Deploying web'), findsOneWidget);
  });
}
