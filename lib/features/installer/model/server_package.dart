import 'dart:math';

import 'package:aqvionai/features/installer/model/server_disk.dart';

/// What of a package can be kept in a folder that the user chooses.
enum FolderUse {
  /// Everything, downloaded from its publisher.
  program,

  /// What it stores. The program itself stays with the system.
  data,
}

/// What the app can install.
enum ServerPackage {
  docker(
    label: 'Docker',
    description: 'Runs apps in containers.',
    hasService: true,
    versions: ['29', '28', '27'],
    diskGigabytes: 3,
    folderUse: FolderUse.data,
    afterRemoval: 'Images, containers and volumes stay on the disk. '
        'Running containers stop.',
  ),
  podman(
    label: 'Podman',
    description: 'Runs containers without a background service.',
    diskGigabytes: 2,
    afterRemoval: 'Images and containers stay on the disk. Running containers '
        'may stop.',
  ),
  java(
    label: 'Java',
    description: 'Development kit (OpenJDK) to build and run Java apps.',
    versions: ['25', '21', '17'],
    defaultVersion: '21',
    folderUse: FolderUse.program,
    afterRemoval: 'All versions listed here are removed. Programs that need '
        'Java stop working.',
  ),
  jenkins(
    label: 'Jenkins',
    description: 'Builds, tests and delivers software by itself.',
    hasService: true,
    note: 'Uses Java 21 or 25, and installs Java 21 if neither is there. To '
        'open it, allow port $jenkinsPort in the firewall of your cloud '
        'provider, but only from your own address. To build from Git, '
        'install Git here too.',
    diskGigabytes: 2,
    afterRemoval: 'Jobs and settings stay in /var/lib/jenkins. Java stays '
        'too.',
  ),
  nodejs(
    label: 'Node.js',
    description: 'Runs JavaScript apps. Includes npm.',
    note: 'Installs the version that your Linux offers, which may be an older '
        'one.',
    folderUse: FolderUse.program,
    afterRemoval: 'Programs that need Node.js stop working.',
  ),
  git(
    label: 'Git',
    description: 'Downloads and tracks source code.',
    afterRemoval: 'Your repositories stay as they are.',
  ),
  nginx(
    label: 'Nginx',
    description: 'Web server and reverse proxy.',
    hasService: true,
    note: 'To reach it from outside, allow port 80 in the firewall of your '
        'cloud provider.',
    afterRemoval: 'Websites on this server go offline. Their files stay, and '
        'so do settings you changed.',
  ),
  mariadb(
    label: 'MariaDB',
    description: 'Database that works like MySQL.',
    hasService: true,
    afterRemoval: 'Your databases stay in /var/lib/mysql. Apps that use them '
        'stop working.',
  ),
  postgresql(
    label: 'PostgreSQL',
    description: 'Database for larger apps.',
    hasService: true,
    afterRemoval: 'Your databases stay in /var/lib. Apps that use them stop '
        'working.',
  ),
  redis(
    label: 'Redis',
    description: 'Fast cache. Newer systems use Valkey, which works the same.',
    hasService: true,
    afterRemoval: 'Apps that use it stop working.',
  ),
  python(
    label: 'Python',
    description: 'Runs Python programs. Includes pip and venv.',
    isTool: true,
    note: 'Installs the version that your Linux offers. Use venv for your own projects, so that they don\'t change the system.',
    afterRemoval: 'Only pip and venv are removed. Python itself stays, as Linux needs it.',
  ),
  zip(
    label: 'Zip and Unzip',
    description: 'Packs and opens .zip files, also those made with WinZip.',
    isTool: true,
    afterRemoval: 'The File Manager may no longer be able to extract .zip files.',
  ),
  vim(
    label: 'Vim',
    description: 'Text editor for the terminal.',
    isTool: true,
    afterRemoval: 'Your files and settings stay.',
  ),
  nano(
    label: 'Nano',
    description: 'Simple text editor for the terminal.',
    isTool: true,
    afterRemoval: 'Your files and settings stay.',
  ),
  curl(
    label: 'curl',
    description: 'Sends web requests and downloads files.',
    isTool: true,
    afterRemoval: 'Scripts that use it stop working, and so do some parts of this app, such as Configure Jenkins.',
  ),
  wget(
    label: 'Wget',
    description: 'Downloads files from the web.',
    isTool: true,
    afterRemoval: 'Scripts that use it stop working.',
  ),
  maven(
    label: 'Maven',
    description: 'Builds Java projects.',
    isTool: true,
    note: 'Your Linux may add its own Java for it.',
    afterRemoval: 'Builds that use it stop working. Downloaded libraries stay in the .m2 folders.',
  ),
  ansible(
    label: 'Ansible',
    description: 'Sets up many servers with playbooks.',
    isTool: true,
    afterRemoval: 'Your playbooks stay as they are.',
  ),
  jq(
    label: 'jq',
    description: 'Reads and changes JSON in the terminal.',
    isTool: true,
    afterRemoval: 'Scripts that use it stop working.',
  ),
  tmux(
    label: 'tmux',
    description: 'Keeps terminal sessions running after you leave.',
    isTool: true,
    afterRemoval: 'Its open sessions end.',
  ),
  rsync(
    label: 'rsync',
    description: 'Copies folders between servers, only what changed.',
    isTool: true,
    afterRemoval: 'Backups and copies that use it stop working.',
  ),
  tree(
    label: 'tree',
    description: 'Shows folders as a tree in the terminal.',
    isTool: true,
    afterRemoval: 'Nothing else changes.',
  );

  const ServerPackage({
    required this.label,
    required this.description,
    required this.afterRemoval,
    this.note,
    this.hasService = false,
    this.isTool = false,
    this.versions = const [],
    this.defaultVersion,
    this.diskGigabytes = 1,
    this.folderUse,
  });

  final String label;
  final String description;

  /// What the user should know before removing it.
  final String afterRemoval;
  final String? note;

  /// Whether it runs in the background.
  final bool hasService;

  /// Small helpers for the terminal and for scripts, shown on their own.
  final bool isTool;

  /// Main versions to choose from, besides the latest unless there is a
  /// [defaultVersion].
  final List<String> versions;
  final String? defaultVersion;

  /// Free space it needs, roughly.
  final int diskGigabytes;

  /// Null if it always goes to the system's own folders.
  final FolderUse? folderUse;
}

/// How a Linux installs software.
enum LinuxFamily { debian, redHat, amazon }

/// [packages] are the names under which the server's Linux installed it. They
/// are empty if it got there in another way.
typedef InstalledPackage = ({String version, List<String> packages});

/// Sets JAVA_HOME and PATH for everyone who signs in.
const javaPathFile = '/etc/profile.d/aqvion-java.sh';

/// Where Jenkins answers.
const jenkinsPort = 8080;

/// Version of Node.js that is downloaded into a folder.
const nodeFolderVersion = '24';

/// Space to use as extra memory, in gigabytes.
const swapGigabytes = 2;

/// [family] is null if the app can't install on this Linux.
typedef ServerInfo = ({
  LinuxFamily? family,

  /// Such as `ubuntu`.
  String systemId,

  /// Such as "Ubuntu 24.04.1 LTS".
  String system,
  String user,

  /// Whether the user may install.
  bool isAllowed,
  int memoryBytes,
  int swapBytes,

  /// On the disk where the system installs software.
  int freeBytes,
  List<ServerDisk> disks,
  Map<ServerPackage, InstalledPackage> installed,

  /// Folders chosen in this app. Docker's stays after it is uninstalled.
  Map<ServerPackage, String> folders,

  /// Folder of the Java whose path this app has set.
  String? javaHome,

  /// Still running, for example from before the connection was lost.
  JobPlan? runningJob,
});

/// [version] is null for the latest.
typedef InstallOptions = ({
  String? version,
  bool compose,
  bool startOnBoot,
  bool withoutSudo,

  /// Null for the system's own folders.
  ServerLocation? location,

  /// Where to add swap. Null to add none.
  ServerLocation? swap,
});

enum JobKind { install, ownScript, uninstall, cleanUp, configure, password }

/// Something that runs on the server, with the names of its steps. [package]
/// is null when cleaning up.
typedef JobPlan = ({ServerPackage? package, JobKind kind, List<String> steps});

enum CheckResult { good, warning, problem }

typedef ServerCheck = ({CheckResult result, String text});

const _gigabyte = 1024 * 1024 * 1024;

extension ServerInfoChecks on ServerInfo {
  /// Package lists of large systems need more than this to be read.
  bool get isShortOfMemory => memoryBytes + swapBytes < 1.4 * _gigabyte;

  /// Disks that can hold swap, the best first.
  List<ServerDisk> get swapDisks => [
        for (final disk in bestDisks)
          // Swap files need special care on Btrfs.
          if (disk.type != 'btrfs' &&
              disk.freeBytes >= (swapGigabytes + 1) * _gigabyte)
            disk,
      ];

  bool get canAddSwap => isShortOfMemory && swapDisks.isNotEmpty;

  /// Disks that keep their files, the one with the most space first.
  List<ServerDisk> get bestDisks => [
        for (final disk in disks)
          if (!disk.isTemporary) disk,
      ]..sort((a, b) => b.freeBytes.compareTo(a.freeBytes));

  /// The disk where the system installs software.
  String get _systemMount {
    var mount = '/';
    for (final disk in disks) {
      if (disk.mount == '/var') mount = disk.mount;
    }
    return mount;
  }

  /// Whether the system's own folders have room for [package].
  bool hasRoomFor(ServerPackage package) =>
      freeBytes >= package.diskGigabytes * _gigabyte;

  bool offers(ServerPackage package) =>
      family != null &&
      !(family == LinuxFamily.amazon && package == ServerPackage.podman);

  /// Amazon Linux has no package for it.
  bool get offersCompose => family != LinuxFamily.amazon;

  /// What could stop an installation of [package].
  List<ServerCheck> checks(ServerPackage package,
      {ServerLocation? location, ServerLocation? swap}) {
    final memory = ((memoryBytes + swapBytes) / _gigabyte).toStringAsFixed(1);
    return [
      if (family == null)
        (
          result: CheckResult.problem,
          text: '$system is not supported. Ubuntu, Debian, Red Hat, Rocky, '
              'Alma, CentOS, Fedora and Amazon Linux 2023 are.',
        )
      else if (!offers(package))
        (
          result: CheckResult.problem,
          text: '$system does not offer ${package.label}.',
        )
      else
        (result: CheckResult.good, text: '$system is supported'),
      isAllowed
          ? (result: CheckResult.good, text: '$user may install software')
          : (
              result: CheckResult.problem,
              text: '$user needs sudo without a password to install software.',
            ),
      ..._diskChecks(package, location, swap),
      if (!isShortOfMemory)
        (result: CheckResult.good, text: '$memory GB of memory (RAM and swap)')
      else if (swap != null)
        (
          result: CheckResult.good,
          text: '$memory GB of memory (RAM and swap), and $swapGigabytes GB '
              'of swap will be added',
        )
      else
        (
          result: CheckResult.warning,
          text: 'Only $memory GB of memory (RAM and swap), which is not disk '
              'space. The server may stop the installation.',
        ),
    ];
  }

  List<ServerCheck> _diskChecks(
      ServerPackage package, ServerLocation? location, ServerLocation? swap) {
    final needed = <String, int>{};
    void need(String mount, int gigabytes) =>
        needed[mount] = (needed[mount] ?? 0) + gigabytes;
    if (location == null) {
      need(_systemMount, package.diskGigabytes);
    } else {
      need(location.mount, package.diskGigabytes);
      if (package.folderUse == FolderUse.data && location.mount != _systemMount) {
        need(_systemMount, 1);
      }
    }
    if (swap != null) need(swap.mount, swapGigabytes);
    return [
      for (final MapEntry(key: mount, value: gigabytes) in needed.entries)
        _diskCheck(mount, gigabytes),
    ];
  }

  ServerCheck _diskCheck(String mount, int gigabytes) {
    final bytes = mount == _systemMount
        ? freeBytes
        : disks.where((d) => d.mount == mount).firstOrNull?.freeBytes ?? 0;
    // Rounded down, so that it never looks like enough when it is not.
    final free =
        (max(bytes, 0) * 10 ~/ _gigabyte / 10).toStringAsFixed(1);
    final name = mount == _systemMount ? 'the main disk' : 'the disk $mount';
    return bytes >= gigabytes * _gigabyte
        ? (
            result: CheckResult.good,
            text: '$free GB of disk space free on $name',
          )
        : (
            result: CheckResult.problem,
            text: 'Only $free GB of disk space is free on $name. About '
                '$gigabytes GB is needed.',
          );
  }
}
