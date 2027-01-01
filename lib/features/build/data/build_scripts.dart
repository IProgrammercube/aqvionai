import 'dart:convert';

import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/build/data/code_analysis.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/model/container.dart';

/// For the Git server. Never log it.
typedef GitLogin = ({String username, String secret});

/// All scripts are given to the server as input, never as part of a command,
/// as other users of the server could read a token there.
String startWithCode(CodeSource source, GitLogin? login) => '''
set -e -o pipefail
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
umask 077
work=\$(mktemp -d /var/tmp/aqvion-build.XXXXXX)
trap 'cd /; rm -rf "\$work"' EXIT
refuse() { echo "$problemMarker\$1"; exit $loginNeededCode; }
stop() { echo "$problemMarker\$1"; exit 1; }
# A program must not be able to write what the app takes for a marker.
plain() { sed -u 's/^@/ @/'; }

address=${shellQuote(source.address)}
host=${shellQuote(hostOf(source.address))}
folder=${shellQuote(source.folder)}
# Nobody else's settings, logins or hooks.
mkdir "\$work/home"
export HOME="\$work/home" GIT_CONFIG_NOSYSTEM=1 GIT_TERMINAL_PROMPT=0 GIT_ALLOW_PROTOCOL=https GIT_LFS_SKIP_SMUDGE=1
${login == null ? 'export GIT_ASKPASS=/bin/false' : '''
printf '%s' ${shellQuote(login.username)} > "\$work/username"
printf '%s' ${shellQuote(login.secret)} > "\$work/token"
# Gives the login to this Git server only, also if it leads to another one.
cat > "\$work/ask" <<'END_OF_ASK'
#!/bin/sh
case "\$1" in
  "Username for 'https://\$ASK_HOST'"*) cat "\$ASK_FOLDER/username";;
  "Password for 'https://"*"@\$ASK_HOST'"*) cat "\$ASK_FOLDER/token";;
  *) exit 1;;
esac
END_OF_ASK
chmod 700 "\$work/ask"
export GIT_ASKPASS="\$work/ask" ASK_HOST="\$host" ASK_FOLDER="\$work"
'''}
# Gets the branch \$1, or the main one if it is empty.
get_code() {
  if timeout 300 git clone -q --depth 1 \${1:+--branch "\$1"} -- "\$address" "\$work/code" 2> "\$work/said"; then return 0; fi
  plain < "\$work/said"
  if grep -qi 'remote branch .* not found' "\$work/said"; then stop "There is no branch called \$1. Check its name."; fi
  if grep -Eqi 'authentication|could not read (username|password)|access denied|not found|invalid (username|credentials)|40[134]' "\$work/said"; then
    refuse "${login == null ? '\$host gives this repository only with a login, or it does not exist.' : '\$host did not accept this login for the repository, or it does not exist.'}"
  fi
  stop "The code could not be fetched from \$host. See the lines above."
}
''';

/// Lets a script be given as input without its commands reading the rest of it.
String wholeScript(String script) => 'main() {\n$script\n}\nmain < /dev/null\n';

/// Says what a script did.
const commitMarker = '@@commit ';
const branchMarker = '@@branch ';
const fileMarker = '@@file ';
const contentMarker = '@@content ';
const secretMarker = '@@secret ';

const _keys = r'AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----'
    r'|gh[pousr]_[A-Za-z0-9]{36}|github_pat_[A-Za-z0-9_]{22}'
    r'|glpat-[A-Za-z0-9_-]{20}';
const _settings = r'''(password|passwd|secret|token|api_?key)[a-z0-9_.-]*'''
    r'''[[:space:]]*[:=][[:space:]]*["']?[^][:space:]"'$<{#(][^[:space:]"']{3}''';

/// Tells where a password or key seems to be in the current folder.
final searchForSecrets = '''
{
  git grep -nIE -e ${shellQuote(_keys)} || true
  git grep -nIiE -e ${shellQuote(_settings)} -- '*.properties' '*.yml' '*.yaml' '*.env' '.env*' '*/.env*' '*.conf' '*.ini' '*.toml' || true
} | cut -d: -f1,2 | sort -u | head -n 10 | sed 's/^/$secretMarker/'
''';

/// Reads the names of the files, the contents of those that tell what it is,
/// and where a password seems to be. The password itself stays on the server.
String checkCodeScript(CodeSource source, GitLogin? login) => wholeScript('''
${startWithCode(source, login)}
get_code ${shellQuote(source.branch)}
cd "\$work/code"
echo "$commitMarker\$(git rev-parse HEAD)"
echo "$branchMarker\$(git rev-parse --abbrev-ref HEAD)"
[ -d "\$folder" ] || [ -z "\$folder" ] || stop "There is no folder \$folder in this branch."
cd "./\$folder"
git -c core.quotepath=off ls-tree -r --name-only HEAD | sed -n '1,${mostFiles}p' | sed 's/^/$fileMarker/'
for file in ${filesToRead.join(' ')} *.csproj; do
  if [ -f "\$file" ] && [ ! -L "\$file" ]; then
    echo "$contentMarker\$file|\$(head -c 200000 "\$file" | base64 | tr -d '\\n')"
  fi
done
$searchForSecrets''');

/// Adds the file [name] to the repository, if the branch is still at [commit].
/// One that is there is only changed if [replaces].
String saveFileScript(CodeSource source, String branch, String commit,
        String name, String text, GitLogin login, {bool replaces = false}) =>
    wholeScript('''
${startWithCode(source, login)}
branch=${shellQuote(branch)}
get_code "\$branch"
cd "\$work/code"
[ "\$(git rev-parse HEAD)" = ${shellQuote(commit)} ] || stop "The code has changed since it was checked. Check it again."
cd "./\$folder"
${replaces ? '[ ! -L $name ]' : '[ ! -e $name ]'} || stop "There is already a $name."
printf '%s' '${encodeText(text)}' | base64 -d > $name
chmod 644 $name
git add -f -- $name
if git diff --cached --quiet; then stop "The same $name is already in the repository."; fi
git -c user.name=${shellQuote(login.username)} -c user.email=${shellQuote('${login.username}@users.noreply.${hostOf(source.address)}')} commit -q -m "${replaces ? 'Update' : 'Add'} $name"
if ! timeout 120 git push -q origin "HEAD:refs/heads/\$branch" 2> "\$work/said"; then
  plain < "\$work/said"
  if grep -Eqi 'protected|hook declined|rule violation' "\$work/said"; then stop "The branch \$branch is protected, so nobody can write to it directly."; fi
  words=\$(sed -n 's/^remote: *//p; s/^fatal: *//p' "\$work/said" | grep -v '^\$' | head -n 1 | cut -c1-200) || true
  words="\${words:+ \$host says: \$words}"
  if grep -Eqi 'denied|403|not granted|not allowed' "\$work/said"; then stop "This token may not write to the repository, so the $name was not saved.\$words Give the token the right to write (at GitHub: Contents, Read and write, for this repository). You can still go on: the build uses it anyway."; fi
  if grep -Eqi 'authentication|invalid (username|credentials)|could not read (username|password)|401' "\$work/said"; then stop "\$host does not accept this login, so the $name was not saved. The token may be wrong, expired or deleted.\$words Save a new one under Jenkins & Connections. You can still go on: the build uses it anyway."; fi
  stop "\$host did not take the $name.\$words"
fi
echo "$commitMarker\$(git rev-parse HEAD)"
''');

String encodeText(String text) => base64.encode(utf8.encode(text));

/// Title of the result that tells the port on which the program answered.
const portResult = 'port';

/// Title of the result that tells its answer, such as `200`.
const answerResult = 'answer';

/// How [buildScript] ends if the registry already has this version.
const versionExistsCode = 42;

/// The steps of [buildScript].
List<String> buildSteps(BuildOrder order) => [
    'Check the server and the login',
    'Get the code',
    'Build the image',
    if (order.isTested) testStep,
    'Push to the registry',
    'Clean up',
  ];

/// The commands of [buildScript] in a simple form, for the user to read.
List<JobCommand> buildCommands(BuildOrder order, String username) {
  final image = '${order.image}:${order.version}';
  final registry = registryOf(order.image);
  final shown = readableQuote(image);
  final address = readableQuote(order.source.address);
  final branch = readableQuote(order.branch);
  final place = readableQuote(
      order.source.folder.isEmpty ? 'code' : 'code/${order.source.folder}');
  final push = order.isTested ? 4 : 3;
  return [
    JobCommand(0, 'docker version', 'Checks that Docker runs on the server.'),
    JobCommand(
        0,
        'docker login --username ${readableQuote(username)} '
        '--password-stdin${registry == dockerHub ? '' : ' ${readableQuote(registry)}'}',
        'Signs in to the registry. The token is passed on hidden, so it is '
        'not part of the command.'),
    if (order.version != 'latest')
      JobCommand(0, 'docker manifest inspect $shown',
          'Looks whether this version is already in the registry.'),
    JobCommand(
        1,
        'git clone --depth 1 ${order.branch.isEmpty ? '' : '--branch $branch '}'
        '$address code',
        'Copies the newest code to the server. Depth 1 leaves out the history, '
        'which is faster.'),
    JobCommand(1, 'cd $place', 'Goes into the folder with the code.'),
    JobCommand(
        2,
        'docker build -t $shown -f Dockerfile .',
        'Follows the Dockerfile line by line and makes the image. -t gives it '
        'its name and version, and the dot means: this folder.'),
    if (order.isTested) ...[
      JobCommand(
          3,
          'docker run -d --name aqvion-build-test '
          '-p 127.0.0.1::${order.port} $shown',
          'Starts the image once as a test. Only the server itself can reach '
          'it, on a free port that Docker chooses.'),
      JobCommand(3, 'docker port aqvion-build-test',
          'Tells which port Docker has chosen.'),
      JobCommand(3, 'curl http://127.0.0.1:<port>/',
          'Opens the program like a browser, to see whether it answers.'),
      JobCommand(3, 'docker logs aqvion-build-test',
          'Shows what the program has written.'),
    ],
    JobCommand(push, 'docker push $shown',
        'Uploads the image to the registry, from where any server can get it.'),
    if (order.isTested)
      JobCommand(push + 1, 'docker rm -f -v aqvion-build-test',
          'Stops the test and removes it.'),
    JobCommand(push + 1, 'rm -rf code',
        'Removes the code from the server. The image stays.'),
  ];
}

/// Builds and pushes an image. Containers that run are not touched. If anything
/// fails, nothing of it stays on the server.
({List<String> steps, String text}) buildScript(
    BuildOrder order, GitLogin? gitLogin, RegistryLogin login) {
  final image = '${order.image}:${order.version}';
  final registry = registryOf(order.image);
  var next = 0;
  String step() => 'echo "$stepMarker${next++}"';
  return (
    steps: buildSteps(order),
    text: '''
${startWithCode(order.source, gitLogin)}
${tellCommands(buildCommands(order, login.username))}${portFunctions}image=${shellQuote(image)}
test=aqvion-build-test
built=
testing=
clean_up() {
  cd /
  if [ -n "\$testing" ]; then docker rm -f -v "\$test" >/dev/null 2>&1 || true; fi
  if [ -n "\$built" ]; then docker image rm "\$image" >/dev/null 2>&1 || true; fi
  rm -rf "\$work"
}
trap clean_up EXIT
login="\$work/docker"
mkdir "\$login"
export BUILDKIT_PROGRESS=plain

${step()}
docker version --format 'Docker {{.Server.Version}}' 2>/dev/null || stop "Docker does not run on this server."
free=\$(df -Pk "\$(docker info --format '{{.DockerRootDir}}')" 2>/dev/null | awk 'NR == 2 { print int(\$4 / 1024) }') || free=
echo "Free disk space: \${free:-unknown} MB"
if [ -n "\$free" ] && [ "\$free" -lt 1500 ]; then
  stop "Less than 1.5 GB of disk space is free. Use Free up space in the Package Installer, then try again."
fi
if printf '%s' ${shellQuote(login.secret)} | docker --config "\$login" login --username ${shellQuote(login.username)} --password-stdin ${registry == dockerHub ? '' : shellQuote(registry)} >/dev/null 2>"\$work/said"; then echo "Signed in to $registry as "${shellQuote(login.username)}
else
  plain < "\$work/said"
  if grep -Eqi 'unauthorized|incorrect|invalid|denied|forbidden|40[13]' "\$work/said"; then
    refuse "$registry did not accept this login. The password or token may have changed or expired."
  fi
  stop "The server could not sign in to $registry. See the lines above."
fi
${order.version == 'latest' ? '' : '''
if docker --config "\$login" manifest inspect "\$image" >/dev/null 2>&1; then
  echo "${problemMarker}Version ${order.version} is already in the registry, so nothing was built. Deploy it, or enter a new version if the code has changed."
  exit $versionExistsCode
fi
'''}
${step()}
get_code ${shellQuote(order.branch)}
cd "\$work/code"
commit=\$(git rev-parse HEAD)
[ "\$commit" = ${shellQuote(order.commit)} ] || stop "The code has changed since it was checked. Check it again."
echo "Commit \$(git rev-parse --short HEAD), \$(git ls-files | wc -l | tr -d ' ') files"
cd "./\$folder"
# The files must be readable for the program in the image.
chmod -R u=rwX,go=rX .
${order.dockerfile == null ? 'file=Dockerfile' : '''
file="\$work/Dockerfile"
printf '%s' '${encodeText(order.dockerfile!)}' | base64 -d > "\$file"
if [ ! -e .dockerignore ]; then
  printf '%s\\n' .git .env node_modules > .dockerignore
  chmod 644 .dockerignore
fi
'''}
${step()}
if ! timeout 3600 docker --config "\$login" build -t "\$image" -f "\$file" . 2>&1 | plain | tee "\$work/said"; then
  if grep -Eqi 'exit code: 137|returned a non-zero code: 137|signal: killed|cannot allocate memory|out of memory|java heap space' "\$work/said"; then
    stop "The server ran out of memory while building. The Package Installer can add swap to it."
  fi
  if grep -qi 'no space left' "\$work/said"; then stop "The disk of the server is full."; fi
  stop "The image could not be built. The output shows why, mostly in its last lines."
fi
built=yes
${!order.isTested ? '' : '''

${step()}
docker rm -f -v "\$test" >/dev/null 2>&1 || true
testing=yes
docker run -d --name "\$test" -p 127.0.0.1::${order.port} "\$image" >/dev/null || stop "The image could not be started. Nothing was pushed."
port=\$(docker port "\$test" ${order.port}/tcp | head -n 1)
target=127.0.0.1:\${port##*:}
inside=${order.port}
seen=
times=0
echo "Started it, waiting for an answer"
n=0
works=
while [ \$n -lt 45 ]; do
  sleep 2
  n=\$((n+1))
  if [ "\$(docker container inspect -f '{{.State.Status}}' "\$test")" != running ]; then
    docker logs --tail 40 "\$test" 2>&1 | plain
    stop "The program in the image ends right after its start, so nothing was pushed. If it needs a database or settings, turn the test off."
  fi
  code=\$(curl -s -o /dev/null -m 3 -w '%{http_code}' "http://\$target/" 2>/dev/null) || true
  if [ -n "\$code" ] && [ "\$code" != 000 ]; then works=yes; break; fi
  other=\$(other_port "\$test" "\$inside")
  if [ -n "\$other" ] && [ "\$other" = "\$seen" ]; then times=\$((times+1)); else times=1; fi
  seen=\$other
  if [ -n "\$other" ] && [ \$times -ge $portSightings ]; then
    echo "The program listens on port \$other, not on \$inside. Using \$other"
    inside=\$other
    target=\$(docker container inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "\$test" | cut -d ' ' -f 1):\$other
  fi
done
if [ -z "\$works" ]; then
  docker logs --tail 40 "\$test" 2>&1 | plain
  echo "Ports that the program uses: \$(echo \$(listening "\$test"))"
  stop "The program does not answer on port \$inside, so nothing was pushed. Check the port, or turn the test off."
fi
echo "It answers on port \$inside"
echo "Its answer: HTTP \$code. The program says:"
docker logs --tail 20 "\$test" 2>&1 | plain || true
echo "$resultMarker$answerResult|\$code"
echo "$resultMarker$portResult|\$inside"
'''}
${step()}
if ! docker --config "\$login" push "\$image" 2>&1 | plain | tee "\$work/said"; then
  if grep -Eqi 'unauthorized|denied|forbidden|authentication required|insufficient' "\$work/said"; then
    refuse "This login may not push to ${order.image}. Create this repository at $registry and give the login Write permission."
  fi
  stop "The image could not be pushed. See the lines above."
fi
built=

${step()}
trap - EXIT
clean_up
echo "Removed the code, the test and the login from this server. The image stays for a deployment."
echo "${resultMarker}Your image|"${shellQuote(image)}
''',
  );
}
