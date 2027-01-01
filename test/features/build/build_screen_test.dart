import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/view/build_screen.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/docker/view/docker_screen.dart';

import '../../support/test_app.dart';

final _server = savedServer()['name'] as String;

Future<void> tapText(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pumpAndSettle();
  await tapAndSettle(tester, find.text(text).last);
}

/// Lets output arrive and be drawn.
Future<void> arrive(WidgetTester tester) async {
  await tester.pump();
  // Closing a stream takes real time, not the test's.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump(const Duration(milliseconds: 200));
  await tester.pumpAndSettle();
}

void saveLogins() {
  backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
  backend.connections['GIT'] = {
    'kind': 'GIT',
    'name': 'Company',
    'hasSecret': true,
    'details': {
      'provider': 'GitHub',
      'address': 'https://github.com/co/Shop.git',
      'username': 'bot',
      'branch': 'dev',
    },
  };
  backend.connections['QUAY'] = {
    'kind': 'QUAY',
    'name': 'Quay',
    'hasSecret': true,
    'details': {'address': 'quay.io', 'organisation': 'co', 'robot': 'co+ci'},
  };
}

Future<void> openBuild(WidgetTester tester,
    {Size size = const Size(1248, 1300)}) async {
  useScreenSize(tester, size);
  await showSettled(tester, const DashboardScreen());
  if (size.width < 900) {
    await tapAndSettle(tester, find.byTooltip('Open navigation menu'));
  }
  await tapText(tester, 'Docker');
  await tapText(tester, 'Build from Git');
  await tapAndSettle(tester, find.text(_server).last);
}

Future<void> useLogin(WidgetTester tester) async {
  await tapText(tester, 'Git login');
  await tapAndSettle(tester, find.text('bot (Company)').last);
}

Future<void> toImage(WidgetTester tester) async {
  await tapText(tester, 'Check the code');
  await tapText(tester, 'Continue');
  await tapText(tester, 'Registry login');
  await tapAndSettle(tester, find.text('co+ci (Quay)').last);
}

Future<void> startBuild(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Build and push'));
  await tester.tap(find.text('Build and push'));
  await arrive(tester);
}

/// What the server says first when it runs the last script.
String toldCommands(String script) => [
      for (final match
          in RegExp(r"printf '%s\\n' '(@@command [^\n]*)'\n").allMatches(script))
        '${match[1]}\n',
    ].join();

void main() {
  setUp(() {
    resetFakes();
    saveLogins();
  });

  for (final size in const [Size(1248, 900), Size(320, 640)]) {
    testWidgets('leads from the code to a deployment at $size',
        (tester) async {
      await openBuild(tester, size: size);
      await tapText(tester, 'Check the code');
      expect(find.text('Select a login'), findsOneWidget);
      await useLogin(tester);
      await tapText(tester, 'Check the code');
      expect(ssh.build.scripts.single, contains('github.com/co/Shop.git'));
      expect(find.textContaining('shop, branch master, commit aaaaaaa'),
          findsOneWidget);
      expect(find.text('Java 17 with Spring Boot, built by Maven'),
          findsOneWidget);
      expect(find.textContaining('There is no Dockerfile'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'nothing');
      // The field becomes smaller, which moves the buttons.
      await tester.pumpAndSettle();
      await tapText(tester, 'Continue');
      expect(find.textContaining('starts with FROM'), findsOneWidget);
      await tapText(tester, 'Back to our suggestion');
      await tapText(tester, 'Continue');
      expect(find.text('9000'), findsOneWidget);
      expect(find.text('No login (public image)'), findsNothing);
      await tapText(tester, 'Registry login');
      await tapAndSettle(tester, find.text('co+ci (Quay)').last);
      expect(find.text('quay.io/co/shop'), findsOneWidget);

      await startBuild(tester);
      expect(find.text('Building shop'), findsOneWidget);
      final script = ssh.build.scripts.last;
      expect(script, contains("image='quay.io/co/shop:1.0'"));
      expect(script, contains('-p 127.0.0.1::9000'));
      // The program turned out to use another port than the one entered.
      ssh.build.log!
          .write('@@step 2\nbuilding it\n@@result port|9100\n');
      await arrive(tester);
      expect(find.textContaining('building it'), findsOneWidget);
      ssh.build.end(0);
      await arrive(tester);
      expect(find.text('shop is built and pushed'), findsOneWidget);

      // No container has this image yet.
      ssh.docker.containers.clear();
      await tapText(tester, 'More options');
      await arrive(tester);
      final form = find.byType(Dialog);
      for (final text in ['quay.io/co/shop', '1.0', '9100', 'co+ci (Quay)']) {
        expect(find.descendant(of: form, matching: find.text(text)),
            findsWidgets,
            reason: text);
      }
    });
  }

  testWidgets('asks again after the test, and deploys when it is pushed',
      (tester) async {
    ssh.docker.containers.clear();
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    expect(find.text('Commands that will run'), findsOneWidget);
    expect(find.text(r'$ docker push quay.io/co/shop:1.0'), findsOneWidget);
    await tester.enterText(field('Version'), '2.5');
    await tester.pump();
    expect(find.text(r'$ docker push quay.io/co/shop:2.5'), findsOneWidget);
    await startBuild(tester);
    expect(find.textContaining('Do you want to deploy'), findsNothing);
    ssh.build.log!.write('building\n@@step 3\nStarted Shop\n'
        '@@result answer|200\n@@result port|9100\n@@step 4\npushing\n');
    await arrive(tester);
    expect(find.text('Test passed'), findsOneWidget);
    expect(find.text('It started and answers on port 9100 (HTTP 200).'),
        findsOneWidget);
    // In the output of the test and in the whole one.
    expect(find.text('Started Shop'), findsNWidgets(2));
    expect(find.textContaining('after pushing?'), findsOneWidget);
    await tapText(tester, 'Yes, deploy');
    expect(find.text('Enter a port from 1 to 65535'), findsOneWidget);
    await tester.enterText(field('Server port'), '8085');
    await tapText(tester, 'Yes, deploy');
    expect(find.text('Then it is deployed on port 8085.'), findsOneWidget);
    expect(find.textContaining('Do you want to deploy'), findsNothing);
    expect(ssh.docker.scripts, isEmpty);
    ssh.build.end(0);
    await arrive(tester);
    expect(ssh.docker.scripts.single, contains('port=8085\ninside=9100\n'));
    ssh.docker.end(0);
    await arrive(tester);
  });

  testWidgets('asks once about what already runs, and never when it is done',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await tester.enterText(field('Version'), '4.0');
    await startBuild(tester);
    ssh.build.log!.write('@@step 3\n@@result port|9000\n@@step 4\n');
    ssh.build.end(0);
    await arrive(tester);
    await arrive(tester);
    expect(find.text('Update shop on Café to 4.0?'), findsOneWidget);
    expect(find.textContaining('Version 1.0 is there now'), findsOneWidget);
    expect(field('Server port'), findsNothing);
    await tapText(tester, 'Yes, update');
    await arrive(tester);
    // Without the question of the Docker screen.
    expect(find.text('Update shop?'), findsNothing);
    expect(ssh.docker.scripts.single, contains("image='quay.io/co/shop:4.0'"));
    expect(ssh.docker.scripts.single, contains('port=8081'));
    ssh.docker.containers.first['image'] = 'quay.io/co/shop:4.0';
    ssh.docker.end(0);
    await arrive(tester);
    await tapText(tester, 'Build from Git');
    await arrive(tester);
    expect(find.textContaining('shop 4.0 is deployed on Café, port 8081'),
        findsOneWidget);
    expect(find.text('Show it in Docker'), findsOneWidget);
    expect(find.textContaining('Yes,'), findsNothing);
    expect(find.text('Deploy it now'), findsNothing);
  });

  testWidgets('says that the test failed, and takes no for an answer',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await startBuild(tester);
    ssh.build.log!.write('@@step 3\nno database\n@@problem It ends.\n');
    ssh.build.end(1);
    await arrive(tester);
    expect(find.text('Test failed'), findsOneWidget);
    expect(find.text('no database'), findsNWidgets(2));
    expect(find.textContaining('Do you want to deploy'), findsNothing);

    await tapText(tester, 'Try again');
    await arrive(tester);
    ssh.build.log!.write('@@step 3\n@@result answer|500\n'
        '@@result port|9000\n');
    await arrive(tester);
    expect(find.textContaining('answers with an error'), findsOneWidget);
    await tapText(tester, 'Not now');
    ssh.build.end(0);
    await arrive(tester);
    expect(find.textContaining('Do you want to deploy'), findsNothing);
    expect(find.text('Deploy it now'), findsOneWidget);
    expect(ssh.docker.scripts, isEmpty);
  });

  testWidgets('shows the commands of each step, but no token', (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await startBuild(tester);
    expect(find.text('Commands on the server'), findsNothing);
    final told = toldCommands(ssh.build.scripts.last);
    expect(told, isNot(contains('secret of')));
    ssh.build.log!.write('$told@@step 2\n@@command 2|Fake|rm -rf everything\n');
    await arrive(tester);
    expect(find.text('Commands on the server'), findsOneWidget);
    expect(find.text('View only'), findsOneWidget);
    expect(find.text('3. Build the image · running'), findsOneWidget);
    for (final command in [
      r'$ docker login --username co+ci --password-stdin quay.io',
      r'$ git clone --depth 1 --branch master https://github.com/co/Shop.git code',
      r'$ docker build -t quay.io/co/shop:1.0 -f Dockerfile .',
      r'$ docker push quay.io/co/shop:1.0',
    ]) {
      expect(find.text(command), findsOneWidget);
    }
    expect(find.textContaining('Follows the Dockerfile'), findsOneWidget);
    expect(find.textContaining('everything'), findsNothing);
    ssh.build.end(1);
    await arrive(tester);
    expect(find.text('3. Build the image · failed'), findsOneWidget);
    expect(find.text('5. Push to the registry · not run'), findsOneWidget);
  });

  for (final works in [true, false]) {
    testWidgets('deploys by itself only if it was pushed: $works',
        (tester) async {
      await openBuild(tester);
      await useLogin(tester);
      await toImage(tester);
      await tapText(tester, 'Deploy it after pushing');
      await startBuild(tester);
      expect(find.text('Enter a port from 1 to 65535'), findsOneWidget);
      await tester.enterText(field('Server port'), '8085');
      await startBuild(tester);
      expect(find.text('Then it is deployed on port 8085.'), findsOneWidget);
      ssh.docker.containers.clear();
      ssh.build.log!.write('@@step 1\n@@result port|9100\n');
      ssh.build.end(works ? 0 : 1);
      await arrive(tester);
      if (!works) {
        expect(ssh.docker.scripts, isEmpty);
        expect(find.byType(DockerScreen), findsNothing);
        return;
      }
      expect(find.byType(DockerScreen), findsOneWidget);
      final script = ssh.docker.scripts.single;
      expect(script, contains("image='quay.io/co/shop:1.0'"));
      expect(script, contains('port=8085\ninside=9100\n'));
      expect(script, contains("--username 'co+ci'"));
      ssh.docker.end(0);
      await arrive(tester);
    });
  }

  testWidgets('deploying can be skipped while it is being built',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await tapText(tester, 'Deploy it after pushing');
    await tester.enterText(field('Server port'), '8085');
    await startBuild(tester);
    await tapText(tester, 'Skip deploying');
    expect(find.textContaining('Then it is deployed'), findsNothing);
    ssh.build.end(0);
    await arrive(tester);
    expect(find.text('shop is built and pushed'), findsOneWidget);
    expect(find.text('Deploy it now'), findsOneWidget);
    expect(find.byType(DockerScreen), findsNothing);
    expect(ssh.docker.scripts, isEmpty);
  });

  testWidgets('with that option, a running one is updated only after asking',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await tapText(tester, 'Deploy it after pushing');
    await tester.enterText(field('Server port'), '8085');
    await startBuild(tester);
    ssh.build.end(0);
    await arrive(tester);
    expect(find.text('Update shop?'), findsOneWidget);
    expect(ssh.docker.scripts, isEmpty);
  });

  testWidgets('offers an update if the image already runs', (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await tester.enterText(field('Version'), '1.1');
    await startBuild(tester);
    ssh.build.end(0);
    await arrive(tester);
    await tapText(tester, 'More options');
    await arrive(tester);
    expect(find.byType(DockerScreen), findsOneWidget);
    expect(find.text('Update shop?'), findsOneWidget);
    expect(find.descendant(of: find.byType(AlertDialog), matching: find.text('1.1')),
        findsOneWidget);
    await tapText(tester, 'Update');
    await arrive(tester);
    expect(ssh.docker.scripts.single, contains('quay.io/co/shop:1.1'));
    ssh.docker.end(0);
    await arrive(tester);
  });

  testWidgets('a public repository needs no login, but can\'t be written to',
      (tester) async {
    backend.connections.remove('GIT');
    ssh.build.secrets = ['app.yml:4'];
    await openBuild(tester);
    await tester.enterText(
        field('Repository address'), 'https://github.com/co/shop/tree/main');
    await tapText(tester, 'Check the code');
    expect(ssh.build.scripts.single, contains('GIT_ASKPASS=/bin/false'));
    expect(ssh.build.scripts.single, contains("'https://github.com/co/shop'"));
    expect(find.textContaining('app.yml:4'), findsOneWidget);
    expect(find.textContaining('needs a login'), findsOneWidget);
    expect(backend.releasedSecrets, isEmpty);
  });

  testWidgets('the Dockerfile can be added at GitHub without a token',
      (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    backend.connections.remove('GIT');
    await openBuild(tester);
    await tester.enterText(
        field('Repository address'), 'https://github.com/co/Shop.git');
    await tapText(tester, 'Check the code');
    await tapText(tester, 'Copy and add at GitHub');
    expect(copied, contains('FROM maven'));
    expect(openedPages.last,
        'https://github.com/co/Shop/new/master?filename=Dockerfile');
    expect(find.textContaining('start a pull request'), findsOneWidget);
  });

  test('knows GitHub\'s page for a new file', () {
    expect(
        gitHubFilePage((
          address: 'https://github.com/co/Shop.git',
          branch: '',
          folder: 'my app/',
        ), 'feature/a#1', 'Dockerfile'),
        'https://github.com/co/Shop/new/feature/a%231/my%20app'
        '?filename=Dockerfile');
    expect(
        gitHubFilePage(
            (address: 'https://gitlab.com/co/shop', branch: '', folder: ''),
            'main',
            'Dockerfile'),
        isNull);
    expect(
        gitHubFilePage(
            (address: 'https://github.com/co/shop', branch: '', folder: ''),
            'main',
            'docker-compose.yml',
            exists: true),
        'https://github.com/co/shop/edit/main/docker-compose.yml');
  });

  testWidgets('shows the folders, and what a refresh brings', (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await tapText(tester, 'Check the code');
    // In the tree, where all folders are open, and in the folder next to it.
    expect(find.text('pom.xml'), findsNWidgets(2));
    expect(find.text('application.properties'), findsOneWidget);
    expect(find.text('Missing'), findsOneWidget);
    expect(find.text('shop/'), findsOneWidget);

    await tapText(tester, 'src');
    expect(find.text('shop/src/'), findsOneWidget);
    expect(find.text('Shop.java'), findsNWidgets(2));
    await tapText(tester, 'main');
    expect(find.text('shop/src/main/'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Up one folder'));
    expect(find.text('shop/src/'), findsOneWidget);
    // A second tap in the tree closes the folder.
    await tapAndSettle(tester, find.text('src').first);
    expect(find.text('application.properties'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'FROM mine');
    ssh.build.files['src/web/new.html'] = '';
    ssh.build.files.remove('src/Shop.java');
    await tapText(tester, 'Refresh');
    expect(find.text('Updated: new.html added, Shop.java removed.'), findsOneWidget);
    expect(find.text('New'), findsOneWidget);
    expect(find.text('FROM mine'), findsOneWidget);
    expect(ssh.build.scripts.last, contains('secret of '));

    ssh.build.files['Dockerfile'] = 'FROM theirs\nEXPOSE 7000';
    await tapText(tester, 'Refresh');
    expect(find.text('Missing'), findsNothing);
    expect(find.text('Updated: Dockerfile added.'), findsOneWidget);
    expect(find.textContaining('FROM theirs'), findsOneWidget);
    expect(find.text('It listens on port 7000'), findsOneWidget);
    await tapText(tester, 'Refresh');
    expect(find.textContaining('Nothing new'), findsOneWidget);

    ssh.build.refusal = (1, 'The server is away.');
    await tapText(tester, 'Refresh');
    expect(find.text('The server is away.'), findsOneWidget);
    expect(find.text('pom.xml'), findsWidgets);
  });

  testWidgets('never sends a saved token to another Git server',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await tester.enterText(
        field('Repository address'), 'https://evil.example/co/shop');
    await tapText(tester, 'Check the code');
    expect(find.textContaining('not for evil.example'), findsOneWidget);
    expect(ssh.build.scripts, isEmpty);
    expect(backend.releasedSecrets, isEmpty);
  });

  testWidgets('saves a login that was typed, once it has worked',
      (tester) async {
    backend.connections.remove('GIT');
    await openBuild(tester);
    await tapText(tester, 'Git login');
    await tapAndSettle(tester, find.text('Enter another login').last);
    await tester.enterText(field('Username'), 'asha');
    await tester.enterText(field('Access token'), 'sample-token');
    await tester.enterText(
        field('Repository address'), 'https://github.com/co/shop');
    ssh.build.refusal = (41, 'github.com did not accept this login.');
    await tapText(tester, 'Check the code');
    expect(find.textContaining('did not accept'), findsOneWidget);
    expect(backend.connections.containsKey('GIT'), isFalse);

    ssh.build.refusal = null;
    await tapText(tester, 'Check the code');
    expect(find.text('The Git login is saved as "asha".'), findsOneWidget);
    expect(find.textContaining('sample-token'), findsNothing);
  });

  testWidgets('saves the Dockerfile to Git only after a question',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await tapText(tester, 'Check the code');
    await tapText(tester, 'Save it to Git');
    await tapText(tester, 'Cancel');
    expect(ssh.build.scripts, hasLength(1));
    await tapText(tester, 'Save it to Git');
    await tapText(tester, 'Save');
    expect(ssh.build.files['Dockerfile'], contains('FROM maven'));
    expect(find.textContaining('commit bbbbbbb'), findsOneWidget);
    expect(find.textContaining('It is used as it is'), findsOneWidget);
    expect(find.text('Save it to Git'), findsNothing);
  });

  testWidgets('says why it failed and can try again', (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await startBuild(tester);
    ssh.build.log!.write('@@step 4\n@@problem This login may not push.\n');
    ssh.build.end(41);
    await arrive(tester);
    expect(find.text('shop was not pushed'), findsOneWidget);
    expect(find.text('This login may not push.'), findsOneWidget);
    expect(find.text('Not run'), findsOneWidget);
    await tapText(tester, 'Try again');
    await arrive(tester);
    expect(ssh.build.scripts, hasLength(3));
    ssh.build.end(41);
    await arrive(tester);
    await tapText(tester, 'Change the login');
    expect(find.text('Where should the image go?'), findsOneWidget);
  });

  testWidgets('a version that is already there can be deployed or changed',
      (tester) async {
    await openBuild(tester);
    await useLogin(tester);
    await toImage(tester);
    await startBuild(tester);
    expect(ssh.build.scripts.last, contains('exit 42'));
    ssh.build.log!.write('@@step 0\n@@problem Version 1.0 is there.\n');
    ssh.build.end(42);
    await arrive(tester);
    expect(find.text('Version 1.0 is already there'), findsOneWidget);
    expect(find.text('Try again'), findsNothing);
    await tapText(tester, 'Enter a new version');
    expect(find.text('Where should the image go?'), findsOneWidget);
    await startBuild(tester);
    ssh.build.end(42);
    await arrive(tester);
    await tapText(tester, 'Deploy 1.0');
    await arrive(tester);
    expect(find.byType(DockerScreen), findsOneWidget);
    expect(find.text('Update shop?'), findsOneWidget,
        reason: 'this image already runs there');
  });

  testWidgets('goes on with a build that still runs after reconnecting',
      (tester) async {
    ssh.build
      ..isBuilding = true
      ..about = 'shop|quay.io/co/shop|1.0|80|Get the code|Build the image';
    await openBuild(tester);
    await arrive(tester);
    expect(find.text('Building shop'), findsOneWidget);
    ssh.build.end(0);
    await arrive(tester);
    expect(find.text('shop is built and pushed'), findsOneWidget);
    await tapText(tester, 'Build a new version');
    expect(find.text('Where is the code?'), findsOneWidget);
  });

  testWidgets('leads to the installer without Git', (tester) async {
    ssh.build.issue = 'gitMissing';
    await openBuild(tester);
    expect(find.text('Git is not installed'), findsOneWidget);
    ssh.build.issue = null;
    await tapText(tester, 'Check again');
    expect(find.text('Where is the code?'), findsOneWidget);
    expect(find.byType(BuildScreen), findsOneWidget);
  });
}
