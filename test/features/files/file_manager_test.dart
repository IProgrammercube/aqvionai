import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_screen.dart';
import 'package:aqvionai/features/files/view/file_manager_screen.dart';
import 'package:aqvionai/features/files/view/folder_tree.dart';
import 'package:aqvionai/features/files/view/text_editor_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';

import '../../support/test_app.dart';

const home = '/home/ubuntu';

Finder button(String label) => find.widgetWithText(OutlinedButton, label);

Future<void> openFiles(WidgetTester tester,
    {Size size = const Size(1400, 1300), bool hasKey = true}) async {
  useScreenSize(tester, size);
  backend.servers
      .add({...savedServer(), if (hasKey) 'sshKeyName': 'aws.pem'});
  await showSettled(tester, const ServerListScreen());
  await tapAndSettle(tester, find.text('Files'));
}

Future<void> tapInRow(WidgetTester tester, String path, String label) async {
  final row = find
      .ancestor(of: find.text(path), matching: find.byType(Container))
      .first;
  await tapAndSettle(
      tester, find.descendant(of: row, matching: button(label)));
}

void main() {
  setUp(resetFakes);

  testWidgets('menu asks for a server, then shows its files in tabs',
      (tester) async {
    useScreenSize(tester, const Size(1400, 1000));
    backend.servers.addAll([
      {...savedServer(), 'sshKeyName': 'aws.pem'},
      {
        ...savedServer(),
        'id': 2,
        'name': 'Second',
        'host': '192.0.2.2',
        'sshKeyName': 'aws.pem',
      },
    ]);
    await showSettled(tester, const DashboardScreen());
    await tester.ensureVisible(find.text('File Manager'));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.text('File Manager'));
    expect(find.text('Choose a server'), findsOneWidget);
    expect(find.text('Another server'), findsNothing);
    await tapAndSettle(tester, find.text('Café'));
    expect(find.byType(FileManagerScreen), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
    expect(find.text('$home/notes.txt'), findsOneWidget);

    await tapAndSettle(tester, find.byTooltip('New tab'));
    await tapAndSettle(tester, find.text('Second'));
    expect(ssh.openHosts, ['192.0.2.1', '192.0.2.2']);
    expect(find.text('Second · ubuntu@192.0.2.2'), findsOneWidget);

    for (final open in [1, 0]) {
      await tapAndSettle(tester, find.byTooltip('Close tab').first);
      await tapAndSettle(
          tester, find.widgetWithText(TextButton, 'Disconnect'));
      expect(ssh.openHosts, hasLength(open));
    }
  });

  testWidgets('shows details and opens folders in every way', (tester) async {
    await openFiles(tester);
    expect(find.text('Disk space: 38 GB available'), findsOneWidget);
    expect(find.text('62 GB used of 100 GB'), findsOneWidget);
    expect(find.text('1.2 GB'), findsOneWidget, reason: 'folder size');
    expect(find.text('SH script'), findsOneWidget);
    expect(find.text('4 Mar 2025'), findsNWidgets(3));

    await tapInRow(tester, '$home/app/', 'View');
    expect(find.text('$home/app/logs/'), findsOneWidget);
    await tapAndSettle(tester, find.byTooltip('Up one folder'));
    expect(find.text('$home/app/'), findsOneWidget);

    Finder inTree(String name) => find.descendant(
        of: find.byType(FolderTree), matching: find.text(name));
    expect(inTree('app'), findsOneWidget);
    await tapAndSettle(tester, inTree('etc'));
    expect(find.text('This folder is empty.'), findsOneWidget);
    expect(inTree('app'), findsNothing, reason: 'other folders are closed');

    ssh.files.denied.add('/home');
    await tapAndSettle(tester, inTree('home'));
    expect(find.text('Permission denied.'), findsOneWidget);
    expect(find.text('This folder is empty.'), findsOneWidget,
        reason: 'stays in the folder');
  });

  testWidgets('creates folders, files and scripts', (tester) async {
    await openFiles(tester);
    Future<void> create(String kind, String name) async {
      await tapAndSettle(tester, button('+ New $kind'));
      await tester.enterText(find.byType(TextFormField), name);
      await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Create'));
    }

    await create('folder', 'a/b');
    expect(find.textContaining('contain "/"'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'app');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Create'));
    expect(find.text('"app" already exists'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), "it's new");
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Create'));
    expect(find.text("$home/it's new/"), findsOneWidget);

    await create('script', 'backup');
    expect(find.byType(TextEditorScreen), findsOneWidget);
    expect(ssh.files.executables, {'$home/backup.sh'});
    expect(ssh.files.items['$home/backup.sh'], '#!/bin/bash\n\n');
  });

  testWidgets('a file is edited, with care for changes by others',
      (tester) async {
    await openFiles(tester);
    await tapInRow(tester, '$home/notes.txt', 'View');
    final save = find.widgetWithText(FilledButton, 'Save');
    await tester.enterText(find.byType(TextField), 'hello world');
    await tester.pump();
    await tapAndSettle(tester, save);
    expect(ssh.files.items['$home/notes.txt'], 'hello world');

    await tester.enterText(find.byType(TextField), 'mine');
    await tester.pump();
    ssh.files.items['$home/notes.txt'] = 'by someone else';
    await tapAndSettle(tester, save);
    expect(find.text('Overwrite newer changes?'), findsOneWidget);
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.files.items['$home/notes.txt'], 'by someone else');

    await tapAndSettle(tester, find.byType(CloseButton));
    await tapAndSettle(tester, find.text('Discard'));
    expect(find.byType(TextEditorScreen), findsNothing);
    expect(ssh.files.items['$home/notes.txt'], 'by someone else');
  });

  testWidgets('files that are not text are not opened', (tester) async {
    ssh.files.items['$home/notes.txt'] = 'a\u0000b';
    await openFiles(tester);
    await tapInRow(tester, '$home/notes.txt', 'View');
    expect(find.byType(TextEditorScreen), findsNothing);
    expect(find.textContaining('not a text file'), findsOneWidget);
  });

  testWidgets('deletes only after confirmation, and never vital folders',
      (tester) async {
    await openFiles(tester);
    await tapInRow(tester, '$home/app/', 'Delete');
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.files.items, contains('$home/app'));
    await tapInRow(tester, '$home/app/', 'Delete');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(ssh.files.items.keys, isNot(contains(startsWith('$home/app'))));
    expect(find.text('$home/app/'), findsNothing);

    await tapAndSettle(tester, find.byTooltip('Up one folder'));
    await tapInRow(tester, '$home/', 'Delete');
    expect(find.textContaining('lock you out'), findsOneWidget);
    expect(find.byType(AlertDialog), findsNothing);
    expect(ssh.files.items, contains(home));
  });

  testWidgets('downloads files and packed folders', (tester) async {
    await openFiles(tester);
    await tapInRow(tester, '$home/notes.txt', 'Download');
    await tapInRow(tester, '$home/app/', 'Zip');
    expect(local.saved, {'notes.txt': 'hello', 'app.zip': 'packed'});
    expect(ssh.files.commands.last,
        "cd '/home/ubuntu' && zip -qry - './app'");

    ssh.packExitCode = 18;
    ScaffoldMessenger.of(tester.element(find.byType(FolderTree)))
        .clearSnackBars();
    await tapInRow(tester, '$home/app/', 'Zip');
    expect(find.textContaining('some files are missing'), findsOneWidget);
    ssh.packExitCode = null;
    ScaffoldMessenger.of(tester.element(find.byType(FolderTree)))
        .clearSnackBars();
    await tapInRow(tester, '$home/app/', 'Zip');
    expect(find.textContaining('not completed'), findsOneWidget);
  });

  testWidgets('uploads, asking before replacing a file', (tester) async {
    await openFiles(tester);
    void choose(String name) => local.chosen = (
          name: name,
          size: 3,
          read: () => Stream.value(utf8.encode('new')),
        );
    choose('fresh.txt');
    await tapAndSettle(tester, button('Upload'));
    expect(ssh.files.items['$home/fresh.txt'], 'new');

    choose('notes.txt');
    await tapAndSettle(tester, button('Upload'));
    await tapAndSettle(tester, find.text('Cancel'));
    expect(ssh.files.items['$home/notes.txt'], 'hello');
    await tapAndSettle(tester, button('Upload'));
    await tapAndSettle(tester, find.text('Replace'));
    expect(ssh.files.items['$home/notes.txt'], 'new');
  });

  Future<void> choose(WidgetTester tester, String path, String action) async {
    final row = find
        .ancestor(of: find.text(path), matching: find.byType(Container))
        .first;
    await tapAndSettle(
        tester,
        find.descendant(
            of: row, matching: find.byTooltip('More actions')));
    await tapAndSettle(tester, find.text(action));
  }

  testWidgets('renames files and folders the user created', (tester) async {
    await openFiles(tester);
    await choose(tester, '$home/notes.txt', 'Rename');
    final rename = find.widgetWithText(FilledButton, 'Rename');
    await tapAndSettle(tester, rename);
    expect(find.text('Enter a different name'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'deploy.sh');
    await tapAndSettle(tester, rename);
    expect(find.text('"deploy.sh" already exists'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField), 'todo.txt');
    await tapAndSettle(tester, rename);
    expect(ssh.files.items['$home/todo.txt'], 'hello');
    expect(find.text('$home/todo.txt'), findsOneWidget);
    expect(find.text('$home/notes.txt'), findsNothing);

    await choose(tester, '$home/app/', 'Rename');
    await tester.enterText(find.byType(TextFormField), 'web');
    await tapAndSettle(tester, rename);
    expect(ssh.files.items, contains('$home/web/logs'));
  });

  testWidgets('files of Linux and of other users have no rename or move',
      (tester) async {
    ssh.files.items.addAll({
      '$home/.ssh': null,
      '$home/.bashrc': '',
      '$home/root.txt': '',
      '/etc/mine.conf': '',
      '/var': null,
      '/var/www': null,
      '/var/www/index.html': '',
    });
    ssh.files.ownedByRoot.addAll({'$home/root.txt', '/var', '/var/www'});
    await openFiles(tester);
    // Only app, notes.txt and deploy.sh.
    expect(find.byTooltip('More actions'), findsNWidgets(3));

    Finder inTree(String name) => find.descendant(
        of: find.byType(FolderTree), matching: find.text(name));
    await tapAndSettle(tester, inTree('etc'));
    expect(find.text('/etc/mine.conf'), findsOneWidget);
    expect(find.byTooltip('More actions'), findsNothing);
    await tapAndSettle(tester, inTree('/ (root)'));
    expect(find.byTooltip('More actions'), findsNothing);
    await tapAndSettle(tester, inTree('var'));
    await tapAndSettle(tester, inTree('www'));
    expect(find.byTooltip('More actions'), findsOneWidget);
  });

  testWidgets('moves a file to a chosen folder, never into Linux folders',
      (tester) async {
    ssh.files.crontab = '0 2 * * * $home/deploy.sh now\n';
    await openFiles(tester);
    await choose(tester, '$home/deploy.sh', 'Move to folder');
    expect(find.textContaining('A cron job uses this path'), findsOneWidget);
    FilledButton move() => tester
        .widget<FilledButton>(find.widgetWithText(FilledButton, 'Move here'));
    expect(move().onPressed, isNull, reason: 'it is in this folder already');

    Finder folder(String name) => find.widgetWithText(ListTile, name);
    for (var i = 0; i < 3; i++) {
      await tapAndSettle(tester, find.byTooltip('Up'));
    }
    await tapAndSettle(tester, folder('etc'));
    expect(move().onPressed, isNull);
    await tapAndSettle(tester, find.byTooltip('Up'));
    await tapAndSettle(tester, folder('home'));
    await tapAndSettle(tester, folder('ubuntu'));
    await tapAndSettle(tester, folder('app'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Move here'));
    expect(ssh.files.items['$home/app/deploy.sh'], 'echo hi');
    expect(find.text('$home/deploy.sh'), findsNothing);

    // Something with the same name is not replaced.
    ssh.files.items['$home/app/notes.txt'] = 'other';
    await choose(tester, '$home/notes.txt', 'Move to folder');
    await tapAndSettle(tester, folder('app'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Move here'));
    expect(ssh.files.items['$home/notes.txt'], 'hello');
    expect(ssh.files.items['$home/app/notes.txt'], 'other');
  });

  testWidgets('a zip file is uploaded and extracted into a new folder',
      (tester) async {
    await openFiles(tester);
    local.chosen =
        (name: 'site.zip', size: 3, read: () => Stream.value([1, 2, 3]));
    await tapAndSettle(tester, button('Upload zip'));
    expect(ssh.files.items['$home/site/index.html'], 'hi');
    expect(find.text('$home/site/'), findsOneWidget);
    // A second one does not replace the first.
    await tapAndSettle(tester, button('Upload zip'));
    expect(ssh.files.items, contains('$home/site-2/index.html'));
    expect(ssh.files.items.keys.where((path) => path.startsWith('$home/.')),
        isEmpty,
        reason: 'nothing temporary is left');
  });

  testWidgets('a zip file on the server is extracted next to it',
      (tester) async {
    ssh.files
      ..items['$home/data.zip'] = 'zip'
      ..zipContents = {'a.txt': 'a', 'b.txt': 'b'};
    await openFiles(tester);
    await choose(tester, '$home/data.zip', 'Extract here');
    expect(ssh.files.items['$home/data/a.txt'], 'a');
    expect(ssh.files.items, contains('$home/data.zip'));

    ssh.files.hasUnzip = false;
    ScaffoldMessenger.of(tester.element(find.byType(FolderTree)))
        .clearSnackBars();
    await choose(tester, '$home/data.zip', 'Extract here');
    expect(find.textContaining('Install "unzip"'), findsOneWidget);
    expect(ssh.files.items, isNot(contains('$home/data-2')));
  });

  testWidgets('cron jobs are added, changed and deleted', (tester) async {
    await openFiles(tester);
    expect(find.text('Daily 02:00'), findsOneWidget);
    await tapAndSettle(tester, button('+ New job'));
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.first, 'often');
    await tester.enterText(fields.last, '/opt/health.sh');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.textContaining('Use five fields'), findsOneWidget);
    await tapAndSettle(tester, find.text('Every 15 min'));
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));
    const others = '# my jobs\nMAILTO=me\n';
    expect(ssh.files.crontab,
        '${others}0 2 * * * /opt/backup.sh\n*/15 * * * * /opt/health.sh\n');

    await tapInRow(tester, '/opt/backup.sh', 'View');
    await tester.enterText(fields.last, '/opt/other.sh');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Save'));
    await tapInRow(tester, '/opt/health.sh', 'Delete');
    await tapAndSettle(tester, find.widgetWithText(FilledButton, 'Delete'));
    expect(ssh.files.crontab, '${others}0 2 * * * /opt/other.sh\n');
  });

  testWidgets('says when cron is not installed', (tester) async {
    ssh.files.crontab = null;
    await openFiles(tester);
    expect(
        find.text('Cron is not installed on this server.'), findsOneWidget);
    expect(
        tester.widget<OutlinedButton>(button('+ New job')).onPressed, isNull);
  });

  testWidgets('phone: actions are in a menu, and a lost connection returns',
      (tester) async {
    await openFiles(tester, size: const Size(360, 740));
    expect(find.byType(FolderTree), findsNothing);
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -400));
    await tester.pumpAndSettle();
    await tapAndSettle(tester, find.byTooltip('Actions').last);
    await tapAndSettle(tester, find.text('Download'));
    expect(local.saved, {'notes.txt': 'hello'});

    ssh.connections.single.close();
    await tester.pumpAndSettle();
    await tester.drag(find.byType(CustomScrollView), const Offset(0, 2000));
    await tester.pumpAndSettle();
    expect(find.textContaining('Disconnected from'), findsOneWidget);
    await tapAndSettle(tester, find.text('Reconnect'));
    expect(find.text('Connected'), findsOneWidget);
  });

  testWidgets('a server without a stored key asks for one', (tester) async {
    await openFiles(tester, hasKey: false);
    expect(ssh.usedKey, isNull);
    await tapAndSettle(tester, find.text('Choose key'));
    expect(ssh.usedKey!.privateKey, 'test key');
    expect(find.text('$home/notes.txt'), findsOneWidget);
  });

  test('names are quoted for the shell', () {
    expect(shellQuote(r"a'b; rm -rf $HOME"), r"'a'\''b; rm -rf $HOME'");
  });
}
