import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

/// [steps] are the titles that the user sees. The script says when each of
/// them begins.
typedef InstallScript = ({List<String> steps, String text});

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

InstallScript joinSteps(LinuxFamily family, List<(String, String)> parts) => (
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
    if (package == ServerPackage.jenkins) _jenkinsPortCheck,
    isDebian ? 'pkg update' : 'echo "Nothing else to prepare"',
  ].join('\n');
  if (location != null && package.folderUse == FolderUse.program) {
    return joinSteps(family, [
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
  return joinSteps(family, [
    ('Prepare the server', prepare),
    // Amazon Linux has Docker in its own repository.
    if (isDocker && family != LinuxFamily.amazon)
      ('Add Docker repository', _dockerRepository(info)),
    if (package == ServerPackage.jenkins) ...[
      ('Prepare Java for Jenkins', _jenkinsJava(family)),
      ('Add Jenkins repository', _jenkinsRepository(family)),
    ],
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
    if (package == ServerPackage.jenkins)
      ('Check that Jenkins answers', _jenkinsCheck),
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

const _jenkinsPortCheck = '''
if command -v ss >/dev/null && ss -ltn | awk '{ print \$4 }' | grep -q ':$jenkinsPort\$'; then
  stop "Another program already uses port $jenkinsPort, which Jenkins needs. Stop that program first."
fi
''';

/// Settings of the Jenkins service made by this app.
const jenkinsSettings = '/etc/systemd/system/jenkins.service.d';

/// Jenkins runs only on some versions of Java. It gets one of its own if the
/// server's usual one does not suit, which stays as it is.
String _jenkinsJava(LinuxFamily family) {
  final package = switch (family) {
    LinuxFamily.debian => 'openjdk-21-jre-headless',
    LinuxFamily.redHat => 'java-21-openjdk-headless',
    LinuxFamily.amazon => 'java-21-amazon-corretto-headless',
  };
  return '''
suits() {
  [ -x "\$1" ] || return 1
  case "\$("\$1" -version 2>&1 | sed -n 's/.*version "\\([0-9]*\\).*/\\1/p')" in 21|25) return 0;; esac
  return 1
}
# The names without the exact version stay the same after updates.
find_java() {
  for java in "\$(command -v java)" /usr/lib/jvm/jre-21/bin/java /usr/lib/jvm/java-21*/bin/java /usr/lib/jvm/jre-25/bin/java /usr/lib/jvm/java-25*/bin/java; do
    if suits "\$java"; then return 0; fi
  done
  java=
  return 1
}
if ! find_java; then
  exists $package || stop "Jenkins needs Java 21 or 25, which this Linux does not offer. Install Java 21 with this app first, and choose a folder for it."
  pkg install ${family == LinuxFamily.debian ? '--no-remove ' : ''}$package
  find_java || stop "Java 21 was installed, but not found afterwards."
fi
echo "Jenkins will use \$java"
"\$java" -version 2>&1
mkdir -p $jenkinsSettings
# Small servers need longer than usual for the first start.
cat > $jenkinsSettings/aqvion.conf <<END
[Service]
Environment="JENKINS_JAVA_CMD=\$java"
TimeoutStartSec=10min
END
''';
}

/// The long-term support releases, from the Jenkins project. Packages are
/// checked against its key.
String _jenkinsRepository(LinuxFamily family) =>
    family == LinuxFamily.debian
        ? '''
if grep -rqs pkg.jenkins.io /etc/apt/sources.list /etc/apt/sources.list.d; then
  echo "Already there"
else
  pkg install --no-remove ca-certificates curl
  install -m 0755 -d /etc/apt/keyrings
  curl -fsSL https://pkg.jenkins.io/debian-stable/jenkins.io-2026.key -o /etc/apt/keyrings/jenkins.asc
  chmod a+r /etc/apt/keyrings/jenkins.asc
  echo "deb [signed-by=/etc/apt/keyrings/jenkins.asc] https://pkg.jenkins.io/debian-stable binary/" > /etc/apt/sources.list.d/jenkins.list
  echo "Added pkg.jenkins.io"
fi
pkg update
'''
        : '''
if grep -rqs pkg.jenkins.io /etc/yum.repos.d; then
  echo "Already there"
else
  cat > /etc/yum.repos.d/jenkins.repo <<'END'
[jenkins]
name=Jenkins-stable
baseurl=https://pkg.jenkins.io/rpm-stable
gpgkey=https://pkg.jenkins.io/rpm-stable/repodata/repomd.xml.key
enabled=1
gpgcheck=1
repo_gpgcheck=1
END
  echo "Added pkg.jenkins.io"
fi
''';

/// Its first password is only pointed to, so that it is in no log.
const _jenkinsCheck = '''
n=0
until code=\$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:$jenkinsPort/login) && [ "\$code" = 200 ]; do
  n=\$((n+1))
  [ \$n -lt 60 ] || stop "Jenkins runs, but does not answer on port $jenkinsPort."
  sleep 2
done
echo "Jenkins answers on port $jenkinsPort"
if [ -s /var/lib/jenkins/secrets/initialAdminPassword ]; then
  echo "${resultMarker}Show the first password in the terminal with|sudo cat /var/lib/jenkins/secrets/initialAdminPassword"
fi
if systemctl is-active --quiet firewalld 2>/dev/null; then
  echo "${resultMarker}This server has its own firewall. Open the port with|sudo firewall-cmd --permanent --add-port=$jenkinsPort/tcp && sudo firewall-cmd --reload"
fi
''';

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
    joinSteps(info.family!, [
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
    joinSteps(info.family!, [
      (
        'Run your script',
        // A shell of its own, so that `exit` and settings in it end with it.
        'bash -c ${shellQuote(script.replaceAll('\r\n', '\n'))} || '
            'stop "Your script ended with an error."',
      ),
      ('Verify installation', _verify(package)),
    ]);

InstallScript uninstallScript(ServerPackage package, ServerInfo info) =>
    joinSteps(info.family!, [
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
${switch (package) {
          ServerPackage.java => 'rm -f $javaPathFile',
          ServerPackage.jenkins =>
            'rm -rf $jenkinsSettings\nsystemctl daemon-reload',
          _ => '',
        }}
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
    // Jenkins draws charts and needs fonts for that.
    (ServerPackage.jenkins, _) => '$install fontconfig jenkins',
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
    (ServerPackage.python, LinuxFamily.debian) =>
      firstOf([['python3'], ['python3-pip'], ['python3-venv']]),
    // It has venv in the package of Python itself.
    (ServerPackage.python, _) => firstOf([['python3'], ['python3-pip']]),
    (ServerPackage.zip, _) => firstOf([['zip'], ['unzip']]),
    (ServerPackage.vim, LinuxFamily.debian) => firstOf([['vim']]),
    (ServerPackage.vim, _) => firstOf([['vim-enhanced']]),
    (ServerPackage.wget, _) => firstOf([['wget', 'wget2-wget']]),
    (ServerPackage.ansible, _) => firstOf([['ansible-core', 'ansible']]),
    (
      ServerPackage.nano ||
          ServerPackage.curl ||
          ServerPackage.maven ||
          ServerPackage.jq ||
          ServerPackage.tmux ||
          ServerPackage.rsync ||
          ServerPackage.tree,
      _
    ) =>
      firstOf([[package.name]]),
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
      ServerPackage.jenkins => ['jenkins'],
      ServerPackage.nodejs =>
        isDebian ? ['nodejs', 'npm'] : ['nodejs', 'nodejs[0-9]*', 'nodejs-npm', 'npm'],
      ServerPackage.git => isDebian ? ['git'] : ['git', 'git-core'],
      ServerPackage.nginx => ['nginx', 'nginx-core', 'nginx-common'],
      ServerPackage.mariadb => ['mariadb*-server', 'mariadb-server-[0-9c]*'],
      ServerPackage.postgresql => isDebian
          ? ['postgresql', 'postgresql-[0-9]*']
          : ['postgresql-server', 'postgresql[0-9]*-server'],
      ServerPackage.redis => ['redis', 'redis-server', 'redis6', 'valkey'],
      // Never Python itself, which Linux needs.
      ServerPackage.python => ['python3-pip', 'python3-venv'],
      ServerPackage.zip => ['zip', 'unzip'],
      ServerPackage.vim => [isDebian ? 'vim' : 'vim-enhanced'],
      ServerPackage.curl => isDebian ? ['curl'] : ['curl', 'curl-minimal'],
      ServerPackage.wget => ['wget', 'wget2-wget'],
      ServerPackage.ansible => ['ansible', 'ansible-core'],
      ServerPackage.nano ||
      ServerPackage.maven ||
      ServerPackage.jq ||
      ServerPackage.tmux ||
      ServerPackage.rsync ||
      ServerPackage.tree =>
        [package.name],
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
      // Asking Jenkins itself would start Java each time.
      ServerPackage.jenkins => _packageVersion('jenkins'),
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
      // Nearly every Linux has Python, but not pip.
      ServerPackage.python =>
        'command -v pip3 >/dev/null && python3 --version 2>/dev/null',
      ServerPackage.zip =>
        'command -v zip >/dev/null && unzip -v 2>/dev/null | head -1',
      // These two are slow to say it themselves.
      ServerPackage.maven => _packageVersion('maven'),
      ServerPackage.ansible => _packageVersion('ansible-core ansible'),
      ServerPackage.tmux => 'tmux -V 2>/dev/null',
      // Without the 2 of "Wget2".
      ServerPackage.wget =>
        "wget --version 2>/dev/null | grep -m1 -o ' [0-9][0-9.]*' | head -1",
      ServerPackage.vim ||
      ServerPackage.nano ||
      ServerPackage.curl ||
      ServerPackage.jq ||
      ServerPackage.rsync ||
      ServerPackage.tree =>
        '${package.name} --version 2>/dev/null | grep -m1 "[0-9]"',
    };

/// The version of the first of [names] that the system's packages contain.
String _packageVersion(String names) =>
    "{ rpm -q --qf '%{VERSION}\\n' $names || dpkg-query -W -f='\${db:Status-Abbrev} \${Version}\\n' $names | sed -n 's/^ii *//p'; } 2>/dev/null | grep -m1 '^[0-9]'";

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
