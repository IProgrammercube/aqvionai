import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/docker/model/container.dart';

/// Marks containers of this app and keeps how they are published.
const deployLabel = 'ai.aqvion.deploy';

/// Names the user whose login downloaded the image, for the next update.
const loginLabel = 'ai.aqvion.login';

/// How the script ends if the registry wants another login.
const loginNeededCode = 41;

/// Holds the settings of each container of this app, readable only by root.
const settingsFolder = '/etc/aqvion-docker';

/// A login for the registry of the image.
typedef RegistryLogin = ({String username, String secret});

String encodePublishing(Publishing p) => [
      p.port,
      p.containerPort,
      p.isPublic ? 'public' : 'local',
      p.dataFolder ?? '',
    ].join('|');

/// Null if this app did not write it.
Publishing? decodePublishing(String? text) {
  final parts = text?.split('|') ?? const [];
  if (parts.length != 4) return null;
  final port = int.tryParse(parts[0]);
  final containerPort = int.tryParse(parts[1]);
  if (port == null || containerPort == null) return null;
  return (
    port: port,
    containerPort: containerPort,
    isPublic: parts[2] == 'public',
    dataFolder: parts[3].isEmpty ? null : parts[3],
  );
}

/// Shell functions that find out on which port a container's program really
/// listens. They read what Linux itself knows, so nothing is needed inside the
/// container. Need root and bash.
///
/// `other_port <container> <port>` prints the port that is used instead of
/// `<port>`. It prints nothing if that one is used, or if it isn't clear.
const portFunctions = r'''
listening() {
  local pid hex
  pid=$(docker container inspect -f '{{.State.Pid}}' "$1" 2>/dev/null) || return 0
  case "$pid" in ''|0|*[!0-9]*) return 0;; esac
  # Without those that only the container itself can reach.
  for hex in $(cat "/proc/$pid/net/tcp" "/proc/$pid/net/tcp6" 2>/dev/null | awk '$4 == "0A" { split($2, at, ":"); if (at[1] !~ /7F$/ && at[1] !~ /^0+01000000$/) print at[2] }' | sort -u); do
    echo "$((16#$hex))"
  done
}
other_port() {
  local found
  found=$(echo $(listening "$1"))
  case " $found " in *" $2 "*|*[0-9]" "[0-9]*|"  ") return 0;; esac
  echo "$found"
}
''';

/// How often another port must be seen before it is used, as a program may
/// open its ports one after the other.
const portSightings = 3;

const _steps = [
  'Check the server',
  'Download the image',
  'Start the container',
  'Check that it works',
];

/// Downloads an image and starts it. If anything fails, the server is left as
/// it was: a new container is removed again, and with an update the earlier one
/// comes back.
({List<String> steps, String text}) deployScript(
    Deployment deployment, String host,
    {RegistryLogin? login}) {
  final Deployment(:name, :publishing, :isUpdate) = deployment;
  final image = '${deployment.image}:${deployment.version}';
  final registry = registryOf(deployment.image);
  final folder = publishing.dataFolder;
  // Without the container port, which can turn out to be another one.
  final label = encodePublishing(publishing).split('|');
  final shown = readableQuote(image);
  final commands = [
    JobCommand(0, 'docker version', 'Checks that Docker runs on the server.'),
    if (!isUpdate)
      JobCommand(0, 'ss -ltn',
          'Lists the ports in use, to see whether ${publishing.port} is free.'),
    if (login != null)
      JobCommand(
          1,
          'docker login --username ${readableQuote(login.username)} '
          '--password-stdin${registry == dockerHub ? '' : ' ${readableQuote(registry)}'}',
          'Signs in to the registry. The token is passed on hidden, so it is '
          'not part of the command.'),
    JobCommand(1, 'docker pull $shown',
        'Downloads the image from the registry to this server.'),
    if (isUpdate) ...[
      JobCommand(2, 'docker stop $name', 'Stops the earlier version.'),
      JobCommand(2, 'docker rename $name $name-before-update',
          'Keeps it, so that it can come back if the new one fails.'),
    ],
    JobCommand(
        2,
        'docker run -d --name $name --restart unless-stopped '
        '-p ${publishing.isPublic ? '' : '127.0.0.1:'}'
        '${publishing.port}:${publishing.containerPort} '
        '--env-file $settingsFolder/$name.env '
        '${folder == null ? '' : '-v ${readableQuote('$name-data:$folder')} '}'
        '$shown',
        'Starts the container in the background. -p connects port '
        '${publishing.port} of the server with port '
        '${publishing.containerPort} inside, and --restart starts it again '
        'after a restart of the server.'),
    JobCommand(3, 'curl http://127.0.0.1:${publishing.port}/',
        'Opens the program like a browser, to see whether it answers.'),
    JobCommand(3, 'docker ps --filter name=$name',
        'Shows that the container runs.'),
    if (isUpdate)
      JobCommand(3, 'docker rm $name-before-update',
          'Removes the earlier version once the new one works.'),
  ];
  return (
    steps: _steps,
    text: '''
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
name=${shellQuote(name)}
old="\$name-before-update"
image=${shellQuote(image)}
port=${publishing.port}
inside=${publishing.containerPort}
settings=$settingsFolder/\$name.env
started=
replaced=
login=
${tellCommands(commands)}refuse() { echo "$problemMarker\$1"; exit $loginNeededCode; }
stop() { echo "$problemMarker\$1"; exit 1; }
there() { docker container inspect "\$1" >/dev/null 2>&1; }
answers() { code=\$(curl -s -o /dev/null -m 3 -w '%{http_code}' "http://127.0.0.1:\$port/" 2>/dev/null) || true; [ -n "\$code" ] && [ "\$code" != 000 ]; }
${portFunctions}undo() {
  [ -z "\$login" ] || rm -rf "\$login"
  if [ -n "\$started" ]; then docker rm -f "\$name" >/dev/null 2>&1 || true; fi
  if [ -n "\$replaced" ]; then
    if docker rename "\$old" "\$name" && docker start "\$name" >/dev/null; then echo "The earlier version runs again."
    else echo "The earlier version could not be started again. It is called \$old."; fi
${isUpdate ? '' : '''
  elif [ -n "\$started" ]; then rm -f "\$settings"
'''}
  fi
}
trap undo EXIT

echo "${stepMarker}0"
docker version --format 'Docker {{.Server.Version}}' 2>/dev/null || stop "Docker does not run on this server."
${isUpdate ? '''
there "\$name" || stop "The container \$name is no longer there."
! there "\$old" || stop "There is still \$old from an earlier update. Remove it first."
''' : '''
! there "\$name" || stop "There is already a container called \$name. Choose another name, or use Update."
if command -v ss >/dev/null && ss -ltn | awk '{ print \$4 }' | grep -q ":\$port\\\$"; then
  stop "Port \$port is already in use on this server. Choose another one."
fi
echo "Port \$port is free"
'''}
echo "${stepMarker}1"
login=\$(mktemp -d)
${login == null ? '' : '''
if printf '%s' ${shellQuote(login.secret)} | docker --config "\$login" login --username ${shellQuote(login.username)} --password-stdin ${registry == dockerHub ? '' : shellQuote(registry)} >/dev/null 2>"\$login/said"; then echo "Signed in to $registry as "${shellQuote(login.username)}
else
  cat "\$login/said"
  if grep -Eqi 'unauthorized|incorrect|invalid|denied|forbidden|40[13]' "\$login/said"; then
    refuse "$registry did not accept this login. The password or token may have changed or expired."
  fi
  stop "The server could not sign in to $registry. See the lines above."
fi
'''}
if ! docker --config "\$login" pull "\$image" 2>"\$login/said"; then
  cat "\$login/said"
  if grep -Eqi 'unauthorized|denied|authentication required|no basic auth' "\$login/said"; then
    refuse "${login == null ? '$registry gives this image only with a login, or it does not exist.' : 'This login works, but may not download this image, or the image does not exist.'}"
  fi
  stop "The image could not be downloaded. Check its name and version."
fi
rm -rf "\$login"; login=

echo "${stepMarker}2"
${isUpdate ? '''
answered=
if answers; then answered=yes; fi
docker stop "\$name" >/dev/null
docker rename "\$name" "\$old" || { docker start "\$name"; stop "The earlier container could not be set aside, so nothing was changed."; }
replaced=yes
''' : '''
mkdir -p $settingsFolder
chmod 700 $settingsFolder
(umask 077; cat > "\$settings" <<'END_OF_SETTINGS'
${deployment.settings.join('\n')}
END_OF_SETTINGS
)
'''}
[ -e "\$settings" ] || { mkdir -p $settingsFolder; (umask 077; : > "\$settings"); }
started=yes
run_it() {
docker run -d --name "\$name" --restart unless-stopped \\
  -p ${publishing.isPublic ? '' : '127.0.0.1:'}\$port:\$inside \\
  --env-file "\$settings" --label ${shellQuote('$deployLabel=${label.first}|')}"\$inside"${shellQuote('|${label.skip(2).join('|')}')} ${login == null ? '' : '--label ${shellQuote('$loginLabel=${login.username}')} '}\\
  ${folder == null ? '' : '-v ${shellQuote('$name-data:$folder')} '}"\$image"
}
run_it || stop "The container could not be started. See the lines above."

echo "${stepMarker}3"
n=0
works=
seen=
times=0
while [ \$n -lt 20 ]; do
  sleep 2
  n=\$((n+1))
  if [ "\$(docker container inspect -f '{{.State.Status}} {{.RestartCount}}' "\$name")" != "running 0" ]; then
    echo "Its last lines:"
    docker logs --tail 40 "\$name" 2>&1 || true
    stop "The program in the container ends right after its start. The output shows its last lines."
  fi
  if answers; then works=yes; break; fi
  other=\$(other_port "\$name" "\$inside")
  if [ -n "\$other" ] && [ "\$other" = "\$seen" ]; then times=\$((times+1)); else times=1; fi
  seen=\$other
  if [ -n "\$other" ] && [ \$times -ge $portSightings ]; then
    echo "The program listens on port \$other in the container, not on \$inside. Starting it again with \$other"
    docker rm -f -v "\$name" >/dev/null
    inside=\$other
    run_it || stop "The container could not be started. See the lines above."
    n=0
    seen=
  fi
done
${isUpdate ? '''
if [ -n "\$answered" ] && [ -z "\$works" ]; then
  docker logs --tail 40 "\$name" 2>&1 || true
  stop "The new version does not answer on port \$port, but the earlier one did."
fi
''' : ''}
started=
if [ -n "\$replaced" ]; then replaced=; docker rm "\$old" >/dev/null || echo "The earlier container \$old could not be removed."; fi
docker ps --filter "name=^/\$name\\\$" --format '{{.Names}}: {{.Status}}'
if [ -n "\$works" ]; then
  echo "It answers on port \$port"
${publishing.isPublic ? '''
  echo "${resultMarker}Open it in your browser|"${shellQuote('${Uri(scheme: 'http', host: host, port: publishing.port)}')}
''' : '''
  echo "${resultMarker}It runs, but only the server itself can reach it|port \$port. To open it in your browser, press Update and turn on: Other computers can reach the port"
'''}
else
  echo "Ports that the program uses in the container: \$(echo \$(listening "\$name"))"
  echo "${resultMarker}It runs, but does not answer like a website on port|\$port. That is normal for databases. Otherwise check the port in the container and its log."
fi
''',
  );
}
