import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/installer/data/install_scripts.dart';
import 'package:aqvionai/features/installer/data/jenkins_setup_script.dart';
import 'package:aqvionai/features/installer/data/package_installer.dart';
import 'package:aqvionai/features/installer/model/jenkins_setup.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/installer_tab.dart';

import '../../support/fake_services.dart';
import '../../support/test_app.dart';

ServerInfo server(LinuxFamily family, String id) => (
      family: family,
      systemId: id,
      system: id,
      user: "o'neil",
      isAllowed: true,
      memoryBytes: 1 << 30,
      swapBytes: 0,
      freeBytes: 8 << 30,
      disks: const [],
      installed: const {},
      folders: const {},
      javaHome: null,
      runningJob: null,
    );

final systems = [
  server(LinuxFamily.debian, 'ubuntu'),
  server(LinuxFamily.debian, 'debian'),
  server(LinuxFamily.redHat, 'rhel'),
  server(LinuxFamily.redHat, 'rocky'),
  server(LinuxFamily.amazon, 'amzn'),
];

const allOptions = (
  version: null,
  compose: true,
  startOnBoot: true,
  withoutSudo: true,
  location: null,
  swap: (mount: '/', name: 'swap'),
);

const jenkinsSetup = JenkinsSetup(
  host: '192.0.2.1',
  user: JenkinsUser(
    name: "o'neil",
    email: 'a@b.example',
    port: 8080,
    password: "it's \$HOME",
    replacesPassword: true,
  ),
  logins: [
    JenkinsLogin(id: 'git-login', label: 'Git', username: 'bot', secret: "'"),
  ],
  repository: (
    address: 'https://github.com/a/b.git',
    branch: 'main',
    login: 'git-login',
  ),
);

/// Opens the installer from the menu for the only server.
Future<void> openInstaller(WidgetTester tester,
    {Size size = const Size(1400, 1800)}) async {
  useScreenSize(tester, size);
  backend.servers.add({...savedServer(), 'sshKeyName': 'aws.pem'});
  await showSettled(tester, const DashboardScreen());
  if (size.width < 900) {
    tester.firstState<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Package Installer'), 200,
        scrollable: find
            .descendant(
                of: find.byType(Drawer), matching: find.byType(Scrollable))
            .first);
  }
  await tapAndSettle(tester, find.text('Package Installer'));
  await tapAndSettle(tester, find.text('Café').last);
}

Future<void> openPackage(WidgetTester tester, ServerPackage package) async {
  await tester.scrollUntilVisible(find.byKey(ValueKey(package)), 200,
      scrollable: find
          .descendant(
              of: find.byType(InstallerTab), matching: find.byType(Scrollable))
          .first);
  await tester.ensureVisible(find.byKey(ValueKey(package)));
  await tapAndSettle(tester, find.byKey(ValueKey(package)));
}

Future<void> tapButton(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> openPackageOption(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.textContaining(text));
  await tapAndSettle(tester, find.textContaining(text));
}

/// Lets output arrive and be drawn.
Future<void> arrive(WidgetTester tester) async {
  await tester.pump();
  // Closing a stream takes real time, not the test's.
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 150));
  await tester.pump(const Duration(milliseconds: 300));
}

FakeLog get job => ssh.installer.logs.last;

void main() {
  setUp(resetFakes);

  test('every script is valid for its shell', () async {
    final scripts = <String, List<String>>{'bash': [], 'sh': [inspectScript(), spaceScript()]};
    for (final info in systems) {
      for (final package in ServerPackage.values) {
        if (!info.offers(package)) continue;
        final versions = package.defaultVersion == null
            ? [null, ...package.versions]
            : package.versions;
        for (final version in versions) {
          final options = (
            version: version,
            compose: info.offersCompose,
            startOnBoot: version == null,
            withoutSudo: true,
            location: version == null || package == ServerPackage.java
                ? (mount: '/data', name: '${package.name}-1')
                : null,
            swap: (mount: '/', name: 'swap'),
          );
          scripts['bash']!.add(installScript(package, info, options).text);
        }
        scripts['bash']!
          ..add(uninstallScript(package, info).text)
          ..add(installScript(package, info, allOptions).text)
          ..add(jenkinsSetupScript(jenkinsSetup, info).text)
          ..add(jenkinsPasswordScript('192.0.2.1', "o'neil", "it's \$HOME", info)
              .text)
          ..add(cleanUpScript(info, {...CleanupKind.values}).text)
          ..add(removalPreview(package, info))
          ..add(ownScript(package, info, "echo 'it''s \$HOME'\r\n").text);
      }
    }
    final folder = Directory.systemTemp.createTempSync('scripts');
    addTearDown(() => folder.deleteSync(recursive: true));
    for (final MapEntry(key: shell, value: texts) in scripts.entries) {
      for (final (i, text) in texts.indexed) {
        File('${folder.path}/$shell$i').writeAsStringSync(text);
      }
      final result = await Process.run('sh', [
        '-c',
        'for f in "\$1/$shell"*; do $shell -n "\$f" || echo "\$f"; done',
        'sh',
        folder.path,
      ]);
      expect('${result.stdout}${result.stderr}', isEmpty);
    }
  }, skip: Platform.isWindows);

  test('packages and steps fit the system', () {
    String text(ServerInfo info, ServerPackage package,
            [InstallOptions options = allOptions]) =>
        installScript(package, info, options).text;
    expect(text(systems[0], ServerPackage.docker),
        allOf(contains('linux/ubuntu/gpg'), contains('--no-remove')));
    expect(text(systems[2], ServerPackage.docker),
        contains('linux/rhel/docker-ce.repo'));
    expect(text(systems[3], ServerPackage.docker),
        contains('linux/centos/docker-ce.repo'));
    expect(text(systems[2], ServerPackage.docker),
        contains(r"usermod -aG docker 'o'\''neil'"));
    expect(text(systems[2], ServerPackage.git), contains("folder='/opt/swap'"));
    const java = (
      version: '17',
      compose: false,
      startOnBoot: false,
      withoutSudo: false,
      location: null,
      swap: null,
    );
    expect(text(systems[1], ServerPackage.java, java),
        allOf(contains('openjdk-17-jdk-headless'), isNot(contains('swapon'))));
    expect(text(systems[4], ServerPackage.java, java),
        contains('java-17-amazon-corretto-devel'));
    expect(installScript(ServerPackage.docker, systems[4], allOptions).steps, [
      'Prepare the server',
      'Install packages',
      'Start service',
      'Allow Docker without sudo',
      'Verify installation',
    ], reason: 'Amazon Linux has Docker itself');
    expect(text(systems[0], ServerPackage.python), contains('python3-venv'));
    expect(text(systems[2], ServerPackage.python),
        allOf(contains('python3-pip'), isNot(contains('python3-venv)'))));
    expect(uninstallScript(ServerPackage.python, systems[2]).text,
        contains("installed 'python3-pip' 'python3-venv'"),
        reason: 'Linux needs Python itself');
    expect(text(systems[0], ServerPackage.vim), contains('pick vim)'));
    expect(text(systems[2], ServerPackage.vim), contains('pick vim-enhanced)'));
    expect(systems[4].offers(ServerPackage.podman), isFalse);
    expect(text(systems[0], ServerPackage.jenkins),
        allOf(contains('debian-stable'), contains('openjdk-21-jre-headless')));
    expect(installScript(ServerPackage.jenkins, systems[2], allOptions).steps, [
      'Prepare the server',
      'Prepare Java for Jenkins',
      'Add Jenkins repository',
      'Install packages',
      'Start service',
      'Check that Jenkins answers',
      'Verify installation',
    ]);
  });

  test('failures are explained in plain words', () {
    expect(explainFailure(['script: line 9: 712 Killed  dnf -y "\$@"'], 137),
        contains('ran out of memory'));
    expect(explainFailure(['Could not resolve host: x'], 1),
        contains('reach the internet'));
    expect(explainFailure(['something odd'], 1), isNull);
  });

  testWidgets('installs Docker and shows every step', (tester) async {
    await openInstaller(tester);
    expect(find.textContaining('Red Hat Enterprise Linux 9.6'), findsOneWidget);
    expect(find.text('Installed 2.47.3'), findsOneWidget);
    expect(find.text('Not installed'), findsNWidgets(21));
    expect(find.text('Tools'), findsOneWidget);

    await openPackage(tester, ServerPackage.docker);
    expect(find.text('192.0.2.1'), findsOneWidget);
    expect(find.textContaining('of swap will be added'), findsOneWidget);
    await tapButton(tester, 'Install Docker');
    final script = ssh.installer.scripts.single;
    expect(script, allOf(contains('docker-compose-plugin'), contains('swapon')));
    expect(script, isNot(contains('usermod')), reason: 'only when chosen');

    job.write('@@step 0\nNothing else\n@@step 1\n@@step 2\n'
        '\x1b[32mUnpacking docker-ce\x1b[0m\n');
    await arrive(tester);
    expect(find.text('Installing Docker'), findsOneWidget);
    expect(find.text('40%'), findsOneWidget);
    expect(find.text('Done'), findsNWidgets(2));
    expect(find.text('Running'), findsOneWidget);
    expect(find.text('Unpacking docker-ce'), findsOneWidget);
    expect(
        tester
            .widget<FilledButton>(
                find.widgetWithText(FilledButton, 'Install Docker'))
            .onPressed,
        isNull);

    ssh.installer.installed['docker'] =
        ('Docker version 29.10.2, build 1', 'docker-ce docker-ce-cli');
    job.write('@@step 3\n@@step 4\nDocker version 29.10.2\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Docker is installed'), findsOneWidget);
    expect(find.text('100%'), findsOneWidget);
    expect(find.textContaining('Docker 29.10.2 is installed'), findsOneWidget);
    expect(find.text('Install Docker'), findsNothing);
    expect(find.text('Uninstall'), findsOneWidget);
  });

  testWidgets('installs Jenkins and says how to open it', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.jenkins);
    expect(find.textContaining('only from your own address'), findsOneWidget);
    await tapButton(tester, 'Install Jenkins');
    expect(ssh.installer.scripts.single,
        allOf(contains('pkg.jenkins.io/rpm-stable'), contains('JENKINS_JAVA_CMD')));
    ssh.installer.installed['jenkins'] = ('2.580.3', 'jenkins');
    job.write([for (var i = 0; i < 7; i++) '@@step $i\n'].join());
    await arrive(tester);
    expect(find.textContaining('http://192.0.2.1:8080'), findsNothing);
    job.write('@@result Show the first password|sudo cat /secret\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Jenkins is installed'), findsOneWidget);
    expect(find.textContaining('http://192.0.2.1:8080'), findsOneWidget);
    expect(find.textContaining('sudo cat /secret'), findsOneWidget);
  });

  testWidgets('explains why an installation failed', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.nginx);
    await tapButton(tester, 'Install Nginx');
    job.write('@@step 0\n@@step 1\nline 8: 99 Killed\n@@exit 137\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Installing Nginx did not work'), findsOneWidget);
    expect(find.textContaining('ran out of memory'), findsOneWidget);
    expect(find.text('Failed'), findsOneWidget);
    expect(find.text('Not run'), findsNWidgets(2));

    await tapButton(tester, 'Install Nginx');
    job.write('@@step 0\n@@problem The port is taken.\n@@exit 1\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('The port is taken.'), findsOneWidget);

    ssh.installer.launchExitCode = 30;
    await tapButton(tester, 'Install Nginx');
    await tester.pumpAndSettle();
    expect(find.textContaining('still running on this server'), findsOneWidget);
  });

  testWidgets('uninstalls only after showing what goes', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.git);
    expect(find.text('Install Git'), findsNothing);
    await tapButton(tester, 'Uninstall');
    await tester.pumpAndSettle();
    expect(find.text('Uninstall Git from Café?'), findsOneWidget);
    expect(find.text('git\nperl-Git'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.installer.scripts, isEmpty);

    await tapButton(tester, 'Uninstall');
    await tester.pumpAndSettle();
    await tapButton(tester, 'Uninstall');
    expect(ssh.installer.scripts.single, contains(r'pkg remove $found'));
    ssh.installer.installed.clear();
    job.write('@@step 0\n@@step 1\n@@step 2\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Git was uninstalled'), findsOneWidget);
    expect(find.text('Install Git'), findsOneWidget);
  });

  testWidgets('does not remove what the server needs', (tester) async {
    ssh.installer.removal =
        '@@problem This would also remove sudo, which the server needs.';
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.git);
    await tapButton(tester, 'Uninstall');
    await tester.pumpAndSettle();
    expect(find.textContaining('would also remove sudo'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('an own script runs only after it was reviewed', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.docker);
    await tapAndSettle(
        tester, find.text('Use my own install script (optional)'));
    local.chosen = (
      name: 'install.sh',
      size: 9,
      read: () => Stream.value(utf8.encode('echo café')),
    );
    await tapAndSettle(tester, find.text('Choose script (.sh)'));
    expect(find.text('echo café'), findsOneWidget);
    expect(find.text('Install Docker Compose plugin'), findsNothing);
    await tapButton(tester, 'Run my script');
    expect(ssh.installer.scripts, isEmpty, reason: 'not reviewed yet');

    await tapButton(tester, 'I have reviewed this script. It runs with root access.');
    await tester.enterText(find.byType(TextField), 'echo two');
    await tester.pump();
    await tapButton(tester, 'Run my script');
    expect(ssh.installer.scripts, isEmpty, reason: 'changed after the review');
    await tapButton(tester, 'I have reviewed this script. It runs with root access.');
    await tapButton(tester, 'Run my script');
    expect(ssh.installer.scripts.single, contains("bash -c 'echo two'"));
    job.end();
    await arrive(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('a lost connection does not lose the installation',
      (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.podman);
    await tapButton(tester, 'Install Podman');
    job.write('@@step 0\n');
    await arrive(tester);
    ssh.connections.last.close();
    job.end();
    await arrive(tester);
    expect(find.textContaining('The server carries on by itself'),
        findsOneWidget);
    expect(find.text('Installing Podman'), findsOneWidget);

    await tapButton(tester, 'Reconnect');
    await arrive(tester);
    expect(ssh.installer.scripts, hasLength(1), reason: 'not started twice');
    job.write('@@step 0\n@@step 1\n@@step 2\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Podman is installed'), findsOneWidget);
  });

  testWidgets('picks up an installation that is still running, on a phone',
      (tester) async {
    ssh.installer.runningJob =
        'java|install|Prepare the server|Install packages|Verify installation';
    await openInstaller(tester, size: const Size(375, 800));
    await arrive(tester);
    expect(find.text('Installing Java'), findsOneWidget);
    ssh.installer.runningJob = null;
    job.write('@@step 0\n@@step 1\n');
    // The connection is there, but the job is gone: the server restarted.
    job.end();
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.textContaining('because it restarted'), findsOneWidget);
    await openPackage(tester, ServerPackage.docker);
    expect(tester.takeException(), isNull);
  });

  testWidgets('says why a server is not suitable', (tester) async {
    ssh.services.access = 'user';
    ssh.installer.facts = {
      'id': 'alpine',
      'release': '3.22',
      'system': 'Alpine Linux v3.22',
      'memory': '4000000',
      'swap': '0',
      'free': '1000000',
    };
    await openInstaller(tester);
    expect(find.text('Not available'), findsNWidgets(21));
    await openPackage(tester, ServerPackage.docker);
    expect(find.textContaining('Alpine Linux v3.22 is not supported'),
        findsOneWidget);
    expect(find.textContaining('needs sudo without a password'),
        findsOneWidget);
    expect(find.textContaining('About 3 GB is needed'), findsOneWidget);
    await tapButton(tester, 'Install Docker');
    expect(ssh.installer.scripts, isEmpty);
  });

  test('disks, folders and memory are judged together', () {
    const gb = 1024 * 1024 * 1024;
    ServerDisk disk(String mount, int free,
            {String type = 'xfs', bool isTemporary = false}) =>
        (
          mount: mount,
          type: type,
          totalBytes: 100 * gb,
          freeBytes: free * gb,
          isTemporary: isTemporary,
        );
    final base = server(LinuxFamily.redHat, 'rhel');
    ServerInfo info(int free, List<ServerDisk> disks) => (
          family: base.family,
          systemId: base.systemId,
          system: base.system,
          user: base.user,
          isAllowed: true,
          memoryBytes: gb,
          swapBytes: 0,
          freeBytes: free * gb,
          disks: disks,
          installed: const {},
          folders: const {},
          javaHome: null,
          runningJob: null,
        );
    bool isPossible(ServerInfo info, ServerPackage package,
            {ServerLocation? location, ServerLocation? swap}) =>
        info
            .checks(package, location: location, swap: swap)
            .every((c) => c.result != CheckResult.problem);

    final full = info(1, [
      disk('/', 1),
      disk('/fast', 90, isTemporary: true),
      disk('/pool', 50, type: 'btrfs'),
      disk('/data', 5),
    ]);
    expect([for (final d in full.bestDisks) d.mount], ['/pool', '/data', '/'],
        reason: 'never a disk that is emptied');
    expect([for (final d in full.swapDisks) d.mount], ['/data']);
    const data = (mount: '/data', name: 'x');
    expect(isPossible(full, ServerPackage.docker), isFalse);
    expect(isPossible(full, ServerPackage.docker, location: data), isTrue);
    expect(isPossible(full, ServerPackage.java, location: data, swap: data),
        isTrue);

    final small = info(4, [disk('/', 4)]);
    const main = (mount: '/', name: 'swap');
    expect(isPossible(small, ServerPackage.docker), isTrue);
    expect(isPossible(small, ServerPackage.docker, swap: main), isFalse,
        reason: 'Docker and swap share the 4 GB');
    expect(main.path, '/opt/swap');
    expect(data.path, '/data/x');
    for (final name in ['', '.', '..', 'a/b', '-rf', "a'b", 'a b', r'$x']) {
      expect(folderNameProblem(name), isNotNull, reason: name);
    }
    expect(folderNameProblem('docker-data_1.0'), isNull);
  });

  testWidgets('offers another disk when the main one is full', (tester) async {
    ssh.installer.facts['free'] = '${1200 * 1024}';
    ssh.installer.disks = [
      '/|xfs|30000000|${1200 * 1024}|',
      '/data|ext4|90000000|${50 * 1024 * 1024}|',
    ];
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.docker);
    expect(find.textContaining('not enough space'), findsOneWidget);
    expect(find.text('/data · 50 GB free (recommended)'), findsOneWidget);
    expect(find.text('/data · 50 GB free'), findsOneWidget,
        reason: 'the only disk with room for swap');
    expect(find.textContaining('/data/docker-data', findRichText: true),
        findsOneWidget);

    final name = find.descendant(
        of: find.byKey(const ValueKey('location')),
        matching: find.byType(TextField));
    await tester.enterText(name, '../etc');
    await tester.pump();
    expect(find.textContaining('Use only letters'), findsOneWidget);
    await tapButton(tester, 'Install Docker');
    expect(ssh.installer.scripts, isEmpty);
    await tester.enterText(name, 'swap');
    await tester.pump();
    expect(find.text('Choose different folders for the two.'), findsOneWidget);

    await tester.enterText(name, 'my-docker');
    await tester.pump();
    await tapButton(tester, 'Install Docker');
    expect(
        ssh.installer.scripts.single,
        allOf(
          contains("folder='/data/my-docker'"),
          contains("folder='/data/swap'"),
          contains('data-root'),
          contains('RequiresMountsFor'),
        ));
    job.end();
    await arrive(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('asks before installing with too little memory', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.git);
    ssh.installer.installed.clear();
    await tapButton(tester, 'Check server');
    await tester.pumpAndSettle();
    await openPackageOption(tester, 'of swap first');
    expect(find.text('Folder name'), findsNothing);
    await tapButton(tester, 'Install Git');
    expect(find.text('Not enough memory'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.installer.scripts, isEmpty);

    await tapButton(tester, 'Install Git');
    await tapAndSettle(tester, find.text('Choose folder for swap'));
    expect(find.text('Folder name'), findsOneWidget);
    await tapButton(tester, 'Install Git');
    expect(ssh.installer.scripts.single, contains("folder='/opt/swap'"));
    job.end();
    await arrive(tester);
    await tester.pumpAndSettle();

    ssh.installer.disks = ['/|xfs|30000000|${2 * 1024 * 1024}|'];
    await tapButton(tester, 'Check server');
    await tester.pumpAndSettle();
    await tapButton(tester, 'Install Git');
    expect(find.textContaining('Free up space first'), findsOneWidget);
    await tapAndSettle(tester, find.text('Install anyway'));
    expect(ssh.installer.scripts, hasLength(2));
    job.end();
    await arrive(tester);
    await tester.pumpAndSettle();
  });

  testWidgets('sets the path of Java and says where everything is',
      (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.java);
    await tapButton(tester, 'A new folder that I choose');
    await tapButton(tester, 'Install Java 21');
    final script = ssh.installer.scripts.single;
    expect(
        script,
        allOf(contains('amazon-corretto-21-'), contains("folder='/opt/java'"),
            contains(javaPathFile), contains('latest_sha256')));

    ssh.installer.installed['java'] = ('openjdk version "21.0.12"', '');
    ssh.installer.facts['java.folder'] = '/opt/java';
    ssh.installer.facts['javaHome'] = '/opt/java';
    job.write('@@step 0\n@@step 1\n@@step 2\n'
        '@@result Java was installed in|/opt/java\n'
        '@@result JAVA_HOME and PATH are set in|$javaPathFile\n'
        '@@step 3\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Java was installed in: /opt/java', findRichText: true),
        findsOneWidget);
    expect(
        find.text('JAVA_HOME and PATH are set in: $javaPathFile',
            findRichText: true),
        findsNWidgets(2),
        reason: 'as the result, and later on the page of Java');
    expect(find.textContaining('need a new tab'), findsOneWidget);

    ssh.installer.removal = 'Folder /opt/java';
    await tapButton(tester, 'Uninstall');
    await tester.pumpAndSettle();
    expect(find.textContaining('with everything in the folder'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
  });

  testWidgets('frees only the space that the user chooses', (tester) async {
    await openInstaller(tester);
    await openPackage(tester, ServerPackage.nginx);
    await tapButton(tester, 'Free up space');
    await tester.pumpAndSettle();
    expect(find.text('Downloaded package files · 300 MB'), findsOneWidget);
    expect(find.textContaining('Old system logs'), findsNothing);
    expect(find.text('/usr/lib'), findsOneWidget);
    expect(find.text('/usr'), findsNothing, reason: 'mostly /usr/lib');
    await tapAndSettle(tester, find.text('Free up 300 MB'));
    final script = ssh.installer.scripts.single;
    expect(script, contains('pkg clean all'));
    expect(script, isNot(contains('coredump')));
    job.write('@@step 0\n@@step 1\n8.3 GB free\n@@exit 0\n');
    await arrive(tester);
    await tester.pumpAndSettle();
    expect(find.text('Space was freed up'), findsOneWidget);
    expect(find.text('Install Nginx'), findsOneWidget);
  });
}
