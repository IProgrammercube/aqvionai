import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// [steps] are the titles that the user sees. The script says when each of
/// them begins.
typedef InstallScript = ({List<String> steps, String text});

const stepMarker = '@@step ';
const problemMarker = '@@problem ';

/// Something to tell the user at the end, as `title|text`.
const resultMarker = '@@result ';

/// `pkg` changes packages, `exists` tells whether one is offered and `pick`
/// returns the first that is.
const _debian = r'''
pkg() { apt-get -o DPkg::Lock::Timeout=300 -y "$@"; }
exists() { apt-cache policy "$1" | grep -q 'Candidate: [^(]'; }
installed() { dpkg-query -W -f='${db:Status-Abbrev} ${Package}\n' "$@" 2>/dev/null | awk '$1 == "ii" { print $2 }'; }
would_remove() { apt-get -s remove "$@" | awk '/^Remv / { print $2 }'; }
''';

const _redHat = r'''
pkg() { dnf -y "$@"; }
exists() { dnf -q list "$1" >/dev/null 2>&1; }
installed() { rpm -qa --qf '%{NAME}\n' "$@" | sort -u; }
would_remove() {
  dnf remove --assumeno "$@" 2>/dev/null | awk '
    $2 ~ /^(x86_64|aarch64|noarch|i686)$/ { print $1; next }
    $1 ~ /^(x86_64|aarch64|noarch|i686)$/ && name != "" { print name }
    { name = (NF == 1) ? $1 : "" }'
}
''';

const _start = r'''
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
export LC_ALL=C DEBIAN_FRONTEND=noninteractive NEEDRESTART_MODE=l
stop() { echo "@@problem $1"; exit 1; }
pick() { for name in "$@"; do if exists "$name"; then echo "$name"; return 0; fi; done; return 1; }
''';

String _functions(LinuxFamily family) =>
    _start + (family == LinuxFamily.debian ? _debian : _redHat);

InstallScript _join(LinuxFamily family, List<(String, String)> parts) => (
      steps: [for (final (title, _) in parts) title],
      text: [
        _functions(family),
        for (final (i, (_, script)) in parts.indexed)
          'echo "$stepMarker$i"\n${script.trim()}\n',
      ].join('\n'),
    );

/// Remembers the folders that the user chose, one file per package.
const _records = '/etc/aqvion-installer';

/// Marks a folder that holds a program installed by the app.
const _marker = '.aqvion-installer';

/// Lets programs of Red Hat systems use a new folder or file, as SELinux goes
/// by its label.
String _label(String type, String path) =>
    'if selinuxenabled 2>/dev/null; then chcon -t $type "$path" || true; fi';

String _swap(ServerLocation location) => '''
folder=${shellQuote(location.path)}
file=\$folder/swapfile
if [ -e "\$file" ] || [ -L "\$folder" ]; then stop "There is already something at \$file. Choose another folder for the swap."; fi
echo "Adding $swapGigabytes GB of swap in \$folder"
mkdir -p "\$folder"
if ! { dd if=/dev/zero of="\$file" bs=1M count=${swapGigabytes * 1024} && chmod 600 "\$file" && mkswap "\$file"; }; then
  rm -f "\$file"
  stop "Swap could not be added. Turn that option off, or choose another folder."
fi
${_label('swapfile_t', r'$file')}
if ! swapon "\$file"; then
  rm -f "\$file"
  stop "This disk can't be used for swap. Turn that option off, or choose another disk."
fi
echo "\$file none swap sw,nofail 0 0" >> /etc/fstab
''';

/// Makes sure that nothing of the user's is in the folder.
String _newFolder(ServerLocation location) => '''
folder=${shellQuote(location.path)}
if [ -L "\$folder" ] || [ -n "\$(ls -A "\$folder" 2>/dev/null)" ]; then
  stop "The folder \$folder is already in use. Choose another name."
fi
''';

InstallScript installScript(
    ServerPackage package, ServerInfo info, InstallOptions options) {
  final family = info.family!;
  final isDebian = family == LinuxFamily.debian;
  final isDocker = package == ServerPackage.docker;
  final location = package.folderUse == null ? null : options.location;
  final prepare = [
    if (location != null) _newFolder(location),
    if (isDocker && location != null)
      'if [ -s /etc/docker/daemon.json ]; then stop "Docker already has '
          'settings in /etc/docker/daemon.json, so its folder can\'t be '
          'chosen here."; fi',
    if (options.swap case final swap?) _swap(swap),
    isDebian ? 'pkg update' : 'echo "Nothing else to prepare"',
  ].join('\n');
  if (location != null && package.folderUse == FolderUse.program) {
    return _join(family, [
      ('Prepare the server', prepare),
      (
        'Download to ${location.path}',
        _download(package, location, options.version),
      ),
      if (package == ServerPackage.java)
        ('Set JAVA_HOME and PATH', _javaPath('home=\$folder')),
      ('Verify installation', _verify(package)),
    ]);
  }
  final dataFolder = location?.path ?? info.folders[package];
  return _join(family, [
    ('Prepare the server', prepare),
    // Amazon Linux has Docker in its own repository.
    if (isDocker && family != LinuxFamily.amazon)
      ('Add Docker repository', _dockerRepository(info)),
    ('Install packages', _packages(package, family, options)),
    if (isDocker && dataFolder != null)
      ('Set the data folder', _dockerFolder(dataFolder)),
    if (package.hasService)
      (
        'Start service',
        '''
${package == ServerPackage.postgresql && !isDebian ? _postgresData : ''}
for unit in ${_units(package)}; do
  if systemctl cat "\$unit" >/dev/null 2>&1; then service=\$unit; break; fi
done
[ -n "\$service" ] || stop "The service of ${package.label} was not found."
systemctl start "\$service" || { journalctl -u "\$service" -n 15 --no-pager; stop "${package.label} is installed, but did not start. See the lines above."; }
systemctl ${options.startOnBoot ? 'enable' : 'disable'} "\$service"${isDocker && !options.startOnBoot ? ' docker.socket' : ''}
systemctl is-active "\$service"
''',
      ),
    if (isDocker && options.withoutSudo)
      (
        'Allow Docker without sudo',
        'usermod -aG docker ${shellQuote(info.user)}\n'
            'echo "This applies from the next connection on"',
      ),
    if (package == ServerPackage.java)
      (
        'Set JAVA_HOME and PATH',
        _javaPath('''
home=
for path in /usr/lib/jvm/java-${options.version}-*; do
  if [ -x "\$path/bin/javac" ]; then home=\$path; break; fi
done
[ -n "\$home" ] || stop "Java was installed, but its folder was not found."'''),
      ),
    ('Verify installation', _verify(package)),
  ]);
}

/// [findHome] is a script that sets `home` to the folder of Java.
String _javaPath(String findHome) => '''
$findHome
cat > $javaPathFile <<END
# Written by Aqvion AI when it installed Java.
export JAVA_HOME="\$home"
export PATH="\\\$JAVA_HOME/bin:\\\$PATH"
END
chmod 644 $javaPathFile
echo "JAVA_HOME=\$home"
others=\$(grep -ls '^[^#]*JAVA_HOME=' /etc/environment /etc/profile /etc/profile.d/*.sh | grep -vx $javaPathFile || true)
if [ -n "\$others" ]; then echo "Note: JAVA_HOME is also set in" \$others; fi
echo "${resultMarker}Java was installed in|\$home"
echo "${resultMarker}JAVA_HOME and PATH are set in|$javaPathFile"
''';

/// Keeps images, containers and volumes in [path]. Since version 29, images
/// are stored by containerd, which has its own setting.
String _dockerFolder(String path) => '''
folder=${shellQuote(path)}
systemctl stop docker.socket docker containerd 2>/dev/null || true
mkdir -p "\$folder/docker" "\$folder/containerd" /etc/docker /etc/containerd $_records
chmod 755 "\$folder"; chmod 710 "\$folder/docker"; chmod 711 "\$folder/containerd"
for part in "\$folder" "\$folder/docker" "\$folder/containerd"; do
  ${_label('container_var_lib_t', r'$part')}
done
printf '{\\n  "data-root": "%s/docker"\\n}\\n' "\$folder" > /etc/docker/daemon.json
config=/etc/containerd/config.toml
[ -s "\$config" ] || echo 'version = 2' > "\$config"
rest=\$(grep -v '^root *=' "\$config" || true)
printf 'root = "%s/containerd"\\n%s\\n' "\$folder" "\$rest" > "\$config"
# Without its disk, Docker would start empty on the main disk.
for unit in docker containerd; do
  mkdir -p "/etc/systemd/system/\$unit.service.d"
  printf '[Unit]\\nRequiresMountsFor=%s\\n' "\$folder" > "/etc/systemd/system/\$unit.service.d/aqvion-folder.conf"
done
systemctl daemon-reload
echo "\$folder" > $_records/docker
echo "${resultMarker}Docker keeps its images and data in|\$folder"
''';

/// Puts a whole program into a new folder, from its publisher's archive.
String _download(
    ServerPackage package, ServerLocation location, String? version) {
  final isJava = package == ServerPackage.java;
  return '''
case "\$(uname -m)" in
  x86_64) arch=x64;;
  aarch64) arch=${isJava ? 'aarch64' : 'arm64'};;
  *) stop "${package.label} can't be downloaded for this kind of processor.";;
esac
folder=${shellQuote(location.path)}
commands="${isJava ? 'java javac jar jshell keytool' : 'node npm npx'}"
for name in \$commands; do
  if [ -e "/usr/local/bin/\$name" ] || [ -L "/usr/local/bin/\$name" ]; then
    stop "There is already another \$name in /usr/local/bin. Remove it first."
  fi
done
for tool in curl tar gzip; do command -v \$tool >/dev/null || pkg install \$tool; done
mkdir -p "\$folder" $_records
# Leaves nothing behind if something fails.
trap 'rm -rf "\$folder"' EXIT
${isJava ? '''
name=amazon-corretto-$version-\$arch-linux-jdk.tar.gz
url=https://corretto.aws/downloads/latest/\$name
expected=\$(curl -fsSL "https://corretto.aws/downloads/latest_sha256/\$name")''' : '''
site=https://nodejs.org/dist/latest-v$nodeFolderVersion.x
line=\$(curl -fsSL "\$site/SHASUMS256.txt" | grep -- "-linux-\$arch.tar.gz\$")
expected=\${line%% *}
name=\${line##* }
url=\$site/\$name'''}
echo "Downloading \$url"
curl -fsSL "\$url" -o "\$folder/download.tar.gz"
actual=\$(sha256sum "\$folder/download.tar.gz")
[ -n "\$expected" ] && [ "\${actual%% *}" = "\$expected" ] || stop "The download is damaged, so it was not used. Try again."
echo "Extracting to \$folder"
tar -xzf "\$folder/download.tar.gz" -C "\$folder" --strip-components=1 --no-same-owner
rm "\$folder/download.tar.gz"
if selinuxenabled 2>/dev/null; then chcon -R -t usr_t "\$folder" && chcon -R -t bin_t "\$folder/bin" || true; fi
echo ${package.name} > "\$folder/$_marker"
trap - EXIT
for name in \$commands; do ln -s "\$folder/bin/\$name" "/usr/local/bin/\$name"; done
echo "\$folder" > $_records/${package.name}
${isJava ? '' : 'echo "$resultMarker${package.label} was installed in|\$folder"'}
''';
}

/// Removes only what [kinds] name.
InstallScript cleanUpScript(ServerInfo info, Set<CleanupKind> kinds) =>
    _join(info.family!, [
      for (final kind in CleanupKind.values)
        if (kinds.contains(kind))
          (
            kind.label,
            switch (kind) {
              CleanupKind.packageCache => info.family == LinuxFamily.debian
                  ? 'pkg clean'
                  : 'pkg clean all',
              CleanupKind.oldLogs => 'journalctl --vacuum-size=100M 2>&1',
              CleanupKind.crashReports =>
                'find /var/lib/systemd/coredump -xdev -type f -delete\n'
                    'echo "Removed"',
              CleanupKind.dockerBuildCache => 'docker builder prune -f',
            },
          ),
      (
        'Check free space',
        'df -Pk /var | awk \'NR == 2 { printf "%.1f GB free\\n", \$4 / 1048576 }\'',
      ),
    ]);

/// Measures what [cleanUpScript] can free, and the largest folders.
String spaceScript() => r'''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
size() { du -xskc "$@" 2>/dev/null | awk 'END { print $1 + 0 }'; }
echo "packageCache=$(size /var/cache/apt/archives /var/cache/dnf /var/cache/libdnf5)"
echo "oldLogs=$(($(size /var/log/journal) - 102400))"
echo "crashReports=$(size /var/lib/systemd/coredump)"
if docker --version 2>/dev/null | grep -q '^Docker version'; then
  echo "dockerBuildCache=$(timeout 10 docker system df --format '{{.Type}}={{.Reclaimable}}' 2>/dev/null | awk -F= '
    $1 == "Build Cache" { n = $2 + 0; u = $2; sub(/^[0-9.]+/, "", u); sub(/ .*/, "", u)
      print int(n * (u == "GB" ? 1000000 : u == "MB" ? 1000 : u == "kB" ? 1 : 0)) }')"
fi
timeout 40 du -xk --max-depth=3 / 2>/dev/null | sort -rn | awk -F '\t' '
  $2 != "/" && $1 > 51200 { print "folder=" $1 "|" $2; if (++n == 40) exit }'
true
''';

/// Runs what the user wrote instead of the automatic installation.
InstallScript ownScript(
        ServerPackage package, ServerInfo info, String script) =>
    _join(info.family!, [
      (
        'Run your script',
        // A shell of its own, so that `exit` and settings in it end with it.
        'bash -c ${shellQuote(script.replaceAll('\r\n', '\n'))} || '
            'stop "Your script ended with an error."',
      ),
      ('Verify installation', _verify(package)),
    ]);

InstallScript uninstallScript(ServerPackage package, ServerInfo info) =>
    _join(info.family!, [
      ('Check what is removed', _removalCheck(package, info.family!)),
      (
        'Remove ${package.label}',
        '''
if [ -n "\$found" ]; then pkg remove \$found; fi
if [ -n "\$folder" ]; then
  for link in /usr/local/bin/*; do
    case "\$(readlink "\$link" || true)" in "\$folder"/*) rm -f "\$link";; esac
  done
  rm -rf -- "\$folder"
  rm -f $_records/${package.name}
  echo "Removed \$folder"
fi
${package == ServerPackage.java ? 'rm -f $javaPathFile' : ''}
''',
      ),
      (
        'Verify removal',
        '[ -z "\$(installed ${_patterns(package, info.family!)})" ] || '
            'stop "${package.label} is still installed."\n'
            'echo "${package.label} was removed"',
      ),
    ]);

/// Lists the packages that [uninstallScript] would remove, one per line.
String removalPreview(ServerPackage package, ServerInfo info) =>
    '${_functions(info.family!)}\n'
    '${_removalCheck(package, info.family!)}\n';

/// Sets `found` to the packages and `folder` to the folder to remove.
String _removalCheck(ServerPackage package, LinuxFamily family) => '''
${package == ServerPackage.docker ? r'''
if command -v kubelet >/dev/null 2>&1; then
  stop "This server runs Kubernetes, which may need Docker's parts. Remove Docker by hand if you are sure."
fi
''' : ''}
folder=
${package.folderUse == FolderUse.program ? '''
folder=\$(cat $_records/${package.name} 2>/dev/null || true)
# Only a folder that this app has filled is ever deleted.
if [ -L "\$folder" ] || ! grep -qsx ${package.name} "\$folder/$_marker"; then folder=; fi
''' : ''}
found=\$(installed ${_patterns(package, family)})
[ -n "\$found\$folder" ] || stop "${package.label} was not installed with the system's packages, so it can't be removed here."
if [ -n "\$found" ]; then
  all=\$(would_remove \$found)
  [ -n "\$all" ] || stop "The server could not work out what would be removed."
  for name in \$all; do
    case "\$name" in
      systemd|sudo|openssh-server|openssh|cloud-init|dnf|yum|apt|rpm|dpkg|bash|coreutils|python3|python3-libs|NetworkManager|netplan.io|kernel|kernel-core|linux-image-*|grub2-*|glibc|libc6)
        stop "This would also remove \$name, which the server needs. Nothing was removed.";;
    esac
  done
  echo "\$all"
fi
if [ -n "\$folder" ]; then echo "Folder \$folder"; fi
''';

String _dockerRepository(ServerInfo info) {
  final id = info.systemId;
  if (info.family == LinuxFamily.debian) {
    return '''
if grep -rqs download.docker.com /etc/apt/sources.list /etc/apt/sources.list.d; then
  echo "Already there"
else
  pkg install --no-remove ca-certificates curl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://download.docker.com/linux/$id/gpg -o /etc/apt/keyrings/docker.asc
  chmod a+r /etc/apt/keyrings/docker.asc
  release=\$(. /etc/os-release && echo "\${UBUNTU_CODENAME:-\$VERSION_CODENAME}")
  echo "deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/$id \$release stable" > /etc/apt/sources.list.d/docker.list
  echo "Added download.docker.com for \$release"
fi
pkg update
''';
  }
  final folder = id == 'rhel' || id == 'fedora' ? id : 'centos';
  return '''
if grep -rqs download.docker.com /etc/yum.repos.d; then
  echo "Already there"
else
  curl -fsSL https://download.docker.com/linux/$folder/docker-ce.repo -o /etc/yum.repos.d/docker-ce.repo
  echo "Added download.docker.com"
fi
''';
}

String _packages(
    ServerPackage package, LinuxFamily family, InstallOptions options) {
  // Never replace or remove something else to make room.
  final install =
      family == LinuxFamily.debian ? 'pkg install --no-remove' : 'pkg install';
  final version = options.version;

  /// Installs the first name of each group that this Linux offers.
  String firstOf(List<List<String>> groups) => [
        for (final (i, names) in groups.indexed)
          'p$i=\$(pick ${names.join(' ')}) || stop "This Linux does not offer '
              '${package.label}${version == null ? '' : ' $version'}."',
        '$install ${[for (final (i, _) in groups.indexed) '"\$p$i"'].join(' ')}',
      ].join('\n');

  return switch ((package, family)) {
    (ServerPackage.docker, LinuxFamily.amazon) => '$install docker',
    (ServerPackage.docker, LinuxFamily.debian) => '''
${version == null ? 'suffix=' : '''
exact=\$(apt-cache madison docker-ce | awk '{ print \$3 }' | grep -m1 -E '^([0-9]+:)?$version\\.') || stop "Docker $version is not offered for this Linux. Choose another version."
suffix="=\$exact"'''}
$install "docker-ce\$suffix" "docker-ce-cli\$suffix" containerd.io docker-buildx-plugin${options.compose ? ' docker-compose-plugin' : ''}
''',
    (ServerPackage.docker, LinuxFamily.redHat) => '''
conflict=\$(installed podman-docker runc)
[ -z "\$conflict" ] || stop "Docker can't be installed next to: \$(echo \$conflict). They usually belong to Podman, so uninstall Podman first."
${version == null ? '' : 'exists "docker-ce-$version.*" || stop "Docker $version is not offered for this Linux. Choose another version."'}
$install "docker-ce${version == null ? '' : '-$version.*'}" "docker-ce-cli${version == null ? '' : '-$version.*'}" containerd.io docker-buildx-plugin${options.compose ? ' docker-compose-plugin' : ''}
''',
    (ServerPackage.podman, _) => firstOf([['podman']]),
    (ServerPackage.java, LinuxFamily.debian) =>
      firstOf([['openjdk-$version-jdk-headless']]),
    (ServerPackage.java, LinuxFamily.redHat) =>
      firstOf([['java-$version-openjdk-devel']]),
    (ServerPackage.java, LinuxFamily.amazon) =>
      firstOf([['java-$version-amazon-corretto-devel']]),
    (ServerPackage.nodejs, LinuxFamily.amazon) => '''
node=\$(pick nodejs24 nodejs22 nodejs20) || stop "This Linux does not offer Node.js."
$install "\$node" "\$node-npm"
''',
    (ServerPackage.nodejs, _) => firstOf([['nodejs'], ['npm', 'nodejs-npm']]),
    (ServerPackage.git, _) => firstOf([['git']]),
    (ServerPackage.nginx, _) => firstOf([['nginx']]),
    (ServerPackage.mariadb, LinuxFamily.amazon) =>
      firstOf([['mariadb118-server', 'mariadb1011-server', 'mariadb105-server']]),
    (ServerPackage.mariadb, _) => firstOf([['mariadb-server']]),
    (ServerPackage.postgresql, LinuxFamily.debian) => firstOf([['postgresql']]),
    (ServerPackage.postgresql, LinuxFamily.redHat) =>
      firstOf([['postgresql-server']]),
    (ServerPackage.postgresql, LinuxFamily.amazon) =>
      firstOf([['postgresql17-server', 'postgresql16-server', 'postgresql15-server']]),
    (ServerPackage.redis, LinuxFamily.debian) => firstOf([['redis-server']]),
    (ServerPackage.redis, _) => firstOf([['redis', 'valkey', 'redis6']]),
  };
}

/// Red Hat systems leave creating the first database to the user.
const _postgresData = r'''
if [ ! -s /var/lib/pgsql/data/PG_VERSION ]; then postgresql-setup --initdb; fi
''';

String _units(ServerPackage package) => switch (package) {
      ServerPackage.redis => 'redis-server redis valkey redis6',
      _ => package.name,
    };

/// The names under which systems install it.
String _patterns(ServerPackage package, LinuxFamily family) {
  final isDebian = family == LinuxFamily.debian;
  return [
    for (final pattern in switch (package) {
      ServerPackage.docker => [
          'docker-ce', 'docker-ce-cli', 'docker-ce-rootless-extras', //
          'docker-buildx-plugin', 'docker-compose-plugin', 'docker-model-plugin',
          'containerd.io', isDebian ? 'docker.io' : 'docker',
        ],
      ServerPackage.podman => ['podman', 'podman-docker'],
      ServerPackage.java => isDebian
          ? ['openjdk-*-jdk*', 'openjdk-*-jre*']
          : ['java-*-openjdk*', 'java-*-amazon-corretto*'],
      ServerPackage.nodejs =>
        isDebian ? ['nodejs', 'npm'] : ['nodejs', 'nodejs[0-9]*', 'nodejs-npm', 'npm'],
      ServerPackage.git => isDebian ? ['git'] : ['git', 'git-core'],
      ServerPackage.nginx => ['nginx', 'nginx-core', 'nginx-common'],
      ServerPackage.mariadb => ['mariadb*-server', 'mariadb-server-[0-9c]*'],
      ServerPackage.postgresql => isDebian
          ? ['postgresql', 'postgresql-[0-9]*']
          : ['postgresql-server', 'postgresql[0-9]*-server'],
      ServerPackage.redis => ['redis', 'redis-server', 'redis6', 'valkey'],
    })
      shellQuote(pattern),
  ].join(' ');
}

/// Prints the version, or nothing.
String _version(ServerPackage package) => switch (package) {
      // Podman can pretend to be Docker.
      ServerPackage.docker => 'docker --version 2>/dev/null | grep "^Docker version"',
      ServerPackage.podman => 'podman --version 2>/dev/null',
      ServerPackage.java =>
        '( if [ -r $javaPathFile ]; then . $javaPathFile; fi; java -version ) 2>&1 | grep -m1 version',
      ServerPackage.nodejs => 'node --version 2>/dev/null',
      ServerPackage.git => 'git --version 2>/dev/null',
      ServerPackage.nginx => 'nginx -v 2>&1 | grep "nginx version"',
      ServerPackage.mariadb =>
        '{ mariadbd --version || /usr/libexec/mariadbd --version; } 2>/dev/null | sed "s/.*Ver //"',
      ServerPackage.postgresql =>
        // Debian keeps it outside the usual folders.
        r'for p in "$(command -v postgres)" /usr/lib/postgresql/*/bin/postgres; do [ ! -x "$p" ] || "$p" --version; done 2>/dev/null | sort -V | tail -1',
      ServerPackage.redis =>
        '{ redis-server --version || redis6-server --version || valkey-server --version; } 2>/dev/null | sed "s/.*v=//"',
    };

String _verify(ServerPackage package) => '''
version=\$(${_version(package)}) || true
[ -n "\$version" ] || stop "Everything ran, but ${package.label} was not found afterwards."
echo "\$version"
''';

/// Describes the server, one fact per line.
String inspectScript() => '''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
( . /etc/os-release; echo "id=\$ID"; echo "release=\$VERSION_ID"; echo "system=\$PRETTY_NAME" )
awk '/^MemTotal:/ { print "memory=" \$2 } /^SwapTotal:/ { print "swap=" \$2 }' /proc/meminfo
echo "free=\$(df -Pk /var | awk 'NR == 2 { print \$4 }')"
df -PTkl | awk 'NR > 1 && \$2 ~ /^(ext[234]|xfs|btrfs)\$/ && \$7 !~ /^\\/boot/ && \$0 ~ /% [A-Za-z0-9\\/._-]+\$/ && !seen[\$1]++ { print \$1, \$2, \$3, \$5, \$7 }' |
while read -r device type total free mount; do
  [ -w "\$mount" ] || continue
  temporary=
  case "\$(lsblk -dno MODEL "\$device" 2>/dev/null)" in *"Instance Storage"*) temporary=yes;; esac
  echo "disk=\$mount|\$type|\$total|\$free|\$temporary"
done
if [ -r $javaPathFile ]; then echo "javaHome=\$(. $javaPathFile; echo "\$JAVA_HOME")"; fi
for record in $_records/*; do
  if [ -f "\$record" ]; then echo "\${record##*/}.folder=\$(cat "\$record")"; fi
done
if command -v dpkg-query >/dev/null 2>&1; then
$_debian
debian=1
else
$_redHat
fi
${[
      for (final package in ServerPackage.values)
        '''
echo "${package.name}.version=\$(${_version(package)})"
if [ -n "\$debian" ]; then p=\$(installed ${_patterns(package, LinuxFamily.debian)}); else p=\$(installed ${_patterns(package, LinuxFamily.redHat)}); fi
echo "${package.name}.packages=\$(echo \$p)"''',
    ].join('\n')}
''';
