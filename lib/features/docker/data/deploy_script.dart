import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/docker/model/container.dart';

/// Marks containers of this app and keeps how they are published.
const deployLabel = 'ai.aqvion.deploy';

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
  return (
    steps: _steps,
    text: '''
set -e
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
name=${shellQuote(name)}
old="\$name-before-update"
image=${shellQuote(image)}
port=${publishing.port}
settings=$settingsFolder/\$name.env
started=
replaced=
login=
stop() { echo "$problemMarker\$1"; exit 1; }
there() { docker container inspect "\$1" >/dev/null 2>&1; }
answers() { code=\$(curl -s -o /dev/null -m 3 -w '%{http_code}' "http://127.0.0.1:\$port/" 2>/dev/null) || true; [ -n "\$code" ] && [ "\$code" != 000 ]; }
undo() {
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
if printf '%s' ${shellQuote(login.secret)} | docker --config "\$login" login --username ${shellQuote(login.username)} --password-stdin ${registry == dockerHub ? '' : shellQuote(registry)} >/dev/null 2>&1; then echo "Signed in to $registry with your saved login"
else echo "$registry did not accept your saved login, so it is tried without"; fi
'''}
docker --config "\$login" pull "\$image" || stop "The image could not be downloaded. Check its name and version. A private image needs a login that is saved under Jenkins & Connections."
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
docker run -d --name "\$name" --restart unless-stopped \\
  -p ${publishing.isPublic ? '' : '127.0.0.1:'}\$port:${publishing.containerPort} \\
  --env-file "\$settings" --label ${shellQuote('$deployLabel=${encodePublishing(publishing)}')} \\
  ${folder == null ? '' : '-v ${shellQuote('$name-data:$folder')} '}"\$image" || stop "The container could not be started. See the lines above."

echo "${stepMarker}3"
n=0
works=
while [ \$n -lt 20 ]; do
  sleep 2
  n=\$((n+1))
  if [ "\$(docker container inspect -f '{{.State.Status}} {{.RestartCount}}' "\$name")" != "running 0" ]; then
    echo "Its last lines:"
    docker logs --tail 40 "\$name" 2>&1 || true
    stop "The program in the container ends right after its start. The output shows its last lines."
  fi
  if answers; then works=yes; break; fi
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
  echo "${resultMarker}It runs, but does not answer like a website on port|\$port. That is normal for databases. Otherwise check the port in the container and its log."
fi
''',
  );
}
