import 'package:aqvionai/core/ssh/server_job.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart' show shellQuote;
import 'package:aqvionai/features/build/data/build_scripts.dart';
import 'package:aqvionai/features/build/data/code_analysis.dart';
import 'package:aqvionai/features/build/data/compose_file.dart';
import 'package:aqvionai/features/build/data/stack_analysis.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/docker/data/deploy_script.dart';
import 'package:aqvionai/features/docker/model/container.dart';

/// Holds a folder for each group of this app, readable only by root.
const stacksFolder = '$settingsFolder/stacks';

/// Title of the group of containers that only exists during a test.
const _testGroup = 'aqvion-stack-test';

const serviceMarker = '@@service ';

/// Told if the repository has a Compose file.
const composeMarker = '@@compose';

/// Titles of results, each followed by the name of a service.
const stackPortResult = 'port ';
const stackAnswerResult = 'answer ';
const stackAddressResult = 'open ';

/// Told as soon as an image is in the registry, also if the next one fails.
const stackPushedResult = 'pushed ';

/// A place for the code of a group, without a folder.
CodeSource codeOf(StackSource source) =>
    (address: source.address, branch: source.branch, folder: '');

/// Finds the folder of each service and tells what is in it. What follows
/// [serviceMarker] belongs to that service.
String checkStackScript(StackSource source, GitLogin? login) {
  final text = StringBuffer('''
${startWithCode(codeOf(source), login)}
get_code ${shellQuote(source.branch)}
cd "\$work/code"
echo "$commitMarker\$(git rev-parse HEAD)"
echo "$branchMarker\$(git rev-parse --abbrev-ref HEAD)"
if [ -e $composeFileName ]; then echo "$composeMarker"; fi
# Folders with a program, those near the top first.
programs() {
  git -c core.quotepath=off ls-tree -r --name-only HEAD | grep -E '(^|/)(Dockerfile|pom\\.xml|build\\.gradle(\\.kts)?|package\\.json|requirements\\.txt|pyproject\\.toml|manage\\.py|go\\.mod|[^/]+\\.csproj|index\\.html)\$' \\
    | grep -Ev '(^|/)(node_modules|target|src|public|static|dist|build)/' | sed -n 's|/[^/]*\$||p' | sort -u | awk -F/ '{ print NF, \$0 }' | sort -s -n -k1,1 | cut -d' ' -f2- || true
}
find_folder() {
  if [ -d "./\$1" ]; then echo "\$1"; return 0; fi
  programs | awk -F/ -v wanted="\$1" '
    function plain(name) { name = tolower(name); gsub(/[^a-z0-9]/, "", name); sub(/(service|api|app)\$/, "", name); return name }
    !found && plain(\$NF) == plain(wanted) { print; found = 1 }'
}
look() {
  local name=\$1 folder=\$2
  if [ -z "\$folder" ]; then folder=\$(find_folder "\$name"); fi
  if [ -z "\$folder" ] || [ ! -d "./\$folder" ]; then
    stop "There is no folder for \$name. Enter it at this service. Folders with a program: \$(programs | head -n 12 | paste -sd, - | sed 's/,/, /g')"
  fi
  echo "$serviceMarker\$folder"
  cd "./\$folder"
  git -c core.quotepath=off ls-tree -r --name-only HEAD | sed -n '1,${mostFiles}p' | sed 's/^/$fileMarker/'
  for file in ${[...filesToRead, ...settingExamples].join(' ')} *.csproj; do
    if [ -f "\$file" ] && [ ! -L "\$file" ]; then
      echo "$contentMarker\$file|\$(head -c 200000 "\$file" | base64 | tr -d '\\n')"
    fi
  done
  cd "\$work/code"
}
''');
  for (final (:name, :folder) in source.services) {
    text.write('look ${shellQuote(name)} ${shellQuote(folder)}\n');
  }
  text.write(searchForSecrets);
  return wholeScript(text.toString());
}

String buildStepOf(StackService service) => 'Build ${service.name}';
const stackTestStep = 'Test them together';
const _pushStep = 'Push the images';
const _startStep = 'Start the services';
const _worksStep = 'Check that they work';

List<String> stackSteps(StackOrder order) => [
      'Check the server and the login',
      if (order.built.isNotEmpty) 'Get the code',
      for (final service in order.built) buildStepOf(service),
      if (order.isTested) stackTestStep,
      if (order.built.isNotEmpty) _pushStep,
      if (order.isDeployed) ...[_startStep, _worksStep],
    ];

String _codeFolder(StackService service) =>
    'code${service.folder == '.' ? '' : '/${service.folder}'}';

/// The commands of [stackScript] in a simple form, for the user to read.
List<JobCommand> stackCommands(StackOrder order, String username) {
  final steps = stackSteps(order);
  final registry = registryOf(order.services.first.image);
  int at(String title) => steps.indexOf(title);
  return [
    JobCommand(0, 'docker compose version',
        'Checks that Docker Compose is there. It starts several containers '
        'together.'),
    JobCommand(
        0,
        'docker login --username ${readableQuote(username)} '
        '--password-stdin${registry == dockerHub ? '' : ' ${readableQuote(registry)}'}',
        'Signs in to the registry. The token is passed on hidden, so it is '
        'not part of the command.'),
    if (order.built.isNotEmpty)
      JobCommand(
          at('Get the code'),
          'git clone --depth 1 ${order.source.branch.isEmpty ? '' : '--branch ${readableQuote(order.source.branch)} '}'
          '${readableQuote(order.source.address)} code',
          'Copies the newest code of all services to the server.'),
    for (final service in order.built)
      JobCommand(
          at(buildStepOf(service)),
          'docker build -t ${readableQuote(service.fullImage)} '
          '${readableQuote(_codeFolder(service))}',
          'Follows the Dockerfile of ${service.name} and makes its image.'),
    if (order.isTested) ...[
      JobCommand(at(stackTestStep), 'docker compose -p $_testGroup up -d',
          'Starts all services${order.database == null ? '' : ' and an empty database'} '
          'as a test. Nobody else can reach them.'),
      for (final service in order.services)
        if (service.port != null)
          JobCommand(
              at(stackTestStep),
              'curl http://<address>:${service.port}/',
              'Opens ${service.name} like a browser, to see whether it '
              'answers.'),
      JobCommand(at(stackTestStep), 'docker compose -p $_testGroup down -v',
          'Stops the test and removes it, with its data.'),
    ],
    for (final service in order.built)
      JobCommand(
          at(_pushStep),
          'docker push ${readableQuote(service.fullImage)}',
          'Uploads the image of ${service.name} to its own repository.'),
    if (order.isDeployed) ...[
      JobCommand(at(_startStep), 'cd $stacksFolder/${order.name}',
          'Goes to the folder with compose.yaml and the passwords.'),
      JobCommand(
          at(_startStep),
          'docker compose up -d --remove-orphans',
          'Starts everything in compose.yaml in the right order. What has not '
          'changed is left running.'),
      for (final service in order.services)
        if (service.serverPort != null)
          JobCommand(
              at(_worksStep),
              'curl http://127.0.0.1:${service.serverPort}/',
              'Opens ${service.name} on the port for the browser.'),
      JobCommand(at(_worksStep), 'docker compose ps',
          'Shows the containers of this group.'),
    ],
  ];
}

/// A line for a settings file. In single quotes, nothing in it is changed.
String _settingLine(String line) {
  final sign = line.indexOf('=');
  return "${line.substring(0, sign)}='${line.substring(sign + 1)}'";
}

String _array(String name, Iterable<Object?> values) =>
    '$name=(${values.map((v) => shellQuote('${v ?? ''}')).join(' ')})\n';

/// Builds, tests, pushes and deploys a group, or only some of this. If a new
/// group fails, it is removed again. If an update fails, the earlier version
/// comes back. Data that was there stays in any case.
({List<String> steps, String text}) stackScript(
    StackOrder order, String host, GitLogin? gitLogin, RegistryLogin login) {
  final steps = stackSteps(order);
  final registry = registryOf(order.services.first.image);
  final needsPassword = order.database != null;
  String step(String title) => 'echo "$stepMarker${steps.indexOf(title)}"';
  final text = StringBuffer('''
${startWithCode(order.source, order.built.isEmpty ? null : gitLogin)}
${tellCommands(stackCommands(order, login.username))}$portFunctions
name=${shellQuote(order.name)}
group=$stacksFolder/\$name
''')
    ..write(_array('services', order.services.map((s) => s.name)))
    ..write(_array('given', order.services.map((s) => s.port)))
    ..write(_array('inside', order.services.map((s) => s.port)))
    ..write(_array('published', order.services.map((s) => s.serverPort)))
    ..write('''
built=()
testing=
changing=
existed=
had_data=
export BUILDKIT_PROGRESS=plain
mkdir "\$work/docker"
export DOCKER_CONFIG="\$work/docker"

real() { timeout "\$1" docker compose -p "\$name" --project-directory "\$group" -f "\$group/compose.yaml" "\${@:2}" 2>&1; }
trial() { timeout "\$1" docker compose -p $_testGroup --project-directory "\$work/test" -f "\$work/test/compose.yaml" "\${@:2}" 2>&1; }

clean_up() {
  cd /
  if [ -n "\$testing" ]; then trial 120 down -v --remove-orphans >/dev/null || true; fi
  for image in \${built[@]+"\${built[@]}"}; do docker image rm "\$image" >/dev/null 2>&1 || true; done
  if [ -n "\$changing" ] && [ -n "\$existed" ]; then
    cp -a "\$work/before/." "\$group/"
    if real 600 up -d --remove-orphans | plain; then echo "The earlier version runs again."
    else echo "The earlier version could not be started again. Its files are in \$group."; fi
  elif [ -n "\$changing" ]; then
    if [ -n "\$had_data" ]; then
      real 120 down --remove-orphans >/dev/null || true
      rm -f "\$group/compose.yaml"
    else
      real 120 down -v --remove-orphans >/dev/null || true
      rm -rf "\$group"
    fi
    echo "The new containers were removed again."
  fi
  rm -rf "\$work"
}
trap clean_up EXIT

# Corrects the ports inside the containers that turned out to be others.
fix_ports() {
  local i
  for i in "\${!services[@]}"; do
    if [ -n "\${published[\$i]}" ] && [ "\${given[\$i]}" != "\${inside[\$i]}" ]; then
      sed "s/\\([\\":]\${published[\$i]}\\):\${given[\$i]}\\"/\\1:\${inside[\$i]}\\"/" "\$1" > "\$1.new"
      mv "\$1.new" "\$1"
    fi
  done
}

# Writes the files next to the Compose file in the folder \$1.
write_settings() {
''');
  for (final service in order.services) {
    final file = '${service.name}.env';
    text.write(service.settings.isEmpty
        ? '  [ -e "\$1/$file" ] || : > "\$1/$file"\n'
        : "  printf '%s\\n' ${service.settings.map((s) => shellQuote(_settingLine(s))).join(' ')} > \"\$1/$file\"\n");
  }
  if (needsPassword) {
    text.write('''
  if ! grep -q '^DB_PASSWORD=' "\$1/.env" 2>/dev/null; then
    password=${shellQuote(order.databasePassword)}
    [ -n "\$password" ] || password=\$(od -An -N 18 -tx1 /dev/urandom | tr -d ' \\n')
    echo "DB_PASSWORD='\$password'" >> "\$1/.env"
  fi
''');
  }
  text.write('''
}

# Waits until every service of the group answers. \$1 is real or trial.
wait_for_all() {
  local run=\$1 i id n=0 missing other code state ready=() seen=() times=()
  while :; do
    sleep 2
    n=\$((n+1))
    missing=
    for i in "\${!services[@]}"; do
      [ -z "\${ready[\$i]-}" ] || continue
      id=\$("\$run" 30 ps -aq "\${services[\$i]}" | tail -n 1) || id=
      state=\$(docker container inspect -f '{{.State.Status}} {{.RestartCount}}' "\$id" 2>/dev/null) || state=
      if [ "\$state" != "running 0" ]; then
        docker logs --tail 40 "\$id" 2>&1 | plain || true
        stop "\${services[\$i]} ends right after its start. The output shows its last lines."
      fi
      if [ -z "\${inside[\$i]}" ]; then
        # It has no port, so it only has to keep running.
        if [ \$n -ge 5 ]; then ready[\$i]=yes; echo "\${services[\$i]} runs"; else missing=yes; fi
        continue
      fi
      address=\$(docker container inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "\$id" | cut -d ' ' -f 1)
      code=\$(curl -s -o /dev/null -m 3 -w '%{http_code}' "http://\$address:\${inside[\$i]}/" 2>/dev/null) || true
      if [ -n "\$code" ] && [ "\$code" != 000 ]; then
        ready[\$i]=yes
        echo "\${services[\$i]} answers on port \${inside[\$i]} (HTTP \$code)"
        echo "$resultMarker$stackPortResult\${services[\$i]}|\${inside[\$i]}"
        echo "$resultMarker$stackAnswerResult\${services[\$i]}|\$code"
        continue
      fi
      missing=yes
      other=\$(other_port "\$id" "\${inside[\$i]}")
      if [ -n "\$other" ] && [ "\$other" = "\${seen[\$i]-}" ]; then times[\$i]=\$((\${times[\$i]}+1)); else times[\$i]=1; fi
      seen[\$i]=\$other
      if [ -n "\$other" ] && [ "\${times[\$i]}" -ge $portSightings ]; then
        echo "\${services[\$i]} listens on port \$other, not on \${inside[\$i]}. Using \$other"
        inside[\$i]=\$other
      fi
    done
    [ -n "\$missing" ] || return 0
    if [ \$n -ge 60 ]; then
      for i in "\${!services[@]}"; do
        [ -z "\${ready[\$i]-}" ] || continue
        id=\$("\$run" 30 ps -aq "\${services[\$i]}" | tail -n 1) || id=
        docker logs --tail 40 "\$id" 2>&1 | plain || true
        stop "\${services[\$i]} does not answer on port \${inside[\$i]}. Check its port, or leave the port empty if it is not a website."
      done
    fi
  done
}
# When Compose could not start them.
explain() {
  "\$1" 30 logs --tail 25 | plain || true
  if grep -Eqi 'unauthorized|denied|authentication required' "\$work/said"; then
    refuse "This login may not download one of the images, or it does not exist. See the lines above."
  fi
  if grep -Eqi 'port is already allocated|address already in use' "\$work/said"; then stop "One of the server ports is already in use. Choose another one."; fi
  if grep -Eqi 'manifest unknown|not found' "\$work/said"; then stop "One of the images does not exist. Check its name and version."; fi
  if grep -qi 'no space left' "\$work/said"; then stop "The disk of the server is full."; fi
  stop "The services could not be started together. See the lines above."
}

echo "${stepMarker}0"
docker version --format 'Docker {{.Server.Version}}' 2>/dev/null || stop "Docker does not run on this server."
docker compose version 2>/dev/null || stop "Docker Compose is not installed on this server."
free=\$(df -Pk "\$(docker info --format '{{.DockerRootDir}}')" 2>/dev/null | awk 'NR == 2 { print int(\$4 / 1024) }') || free=
echo "Free disk space: \${free:-unknown} MB"
if [ -n "\$free" ] && [ "\$free" -lt ${1000 + 500 * order.services.length} ]; then
  stop "Less than ${(1000 + 500 * order.services.length) / 1000} GB of disk space is free. Use Free up space in the Package Installer, then try again."
fi
if printf '%s' ${shellQuote(login.secret)} | docker login --username ${shellQuote(login.username)} --password-stdin ${registry == dockerHub ? '' : shellQuote(registry)} >/dev/null 2>"\$work/said"; then echo "Signed in to $registry as "${shellQuote(login.username)}
else
  plain < "\$work/said"
  if grep -Eqi 'unauthorized|incorrect|invalid|denied|forbidden|40[13]' "\$work/said"; then
    refuse "$registry did not accept this login. The password or token may have changed or expired."
  fi
  stop "The server could not sign in to $registry. See the lines above."
fi
''');
  for (final service in order.services) {
    if (service.isBuilt && service.version == 'latest') continue;
    final image = shellQuote(service.fullImage);
    text.write(service.isBuilt
        ? '''
if docker manifest inspect $image >/dev/null 2>&1; then
  echo "${problemMarker}Version ${service.version} of ${service.name} is already in the registry, so nothing was built. Enter a new version, or untick Build a new version to use the one that is there."
  exit $versionExistsCode
fi
'''
        : '''
if ! docker image inspect $image >/dev/null 2>&1 && ! docker manifest inspect $image >/dev/null 2>"\$work/said"; then
  plain < "\$work/said"
  stop "Version ${service.version} of ${service.name} was not found in the registry. Check its image and version, or tick Build a new version."
fi
''');
  }
  if (order.isDeployed) {
    text.write('''
if [ -f "\$group/compose.yaml" ]; then existed=yes
elif [ -n "\$(docker ps -aq --filter "label=com.docker.compose.project=\$name")" ]; then
  stop "There are already containers of another group called \$name. Choose another name."
fi
[ -z "\$(docker volume ls -q --filter "label=com.docker.compose.project=\$name")" ] || had_data=yes
for port in \${published[@]+"\${published[@]}"}; do
  [ -n "\$port" ] || continue
  if docker ps --filter "label=com.docker.compose.project=\$name" --format '{{.Ports}}' | grep -q ":\$port->"; then continue; fi
  if command -v ss >/dev/null && ss -ltn | awk '{ print \$4 }' | grep -q ":\$port\\\$"; then
    stop "Port \$port is already in use on this server. Choose another one."
  fi
done
echo "The server ports are free"
''');
  }
  if (order.built.isNotEmpty) {
    text.write('''

${step('Get the code')}
get_code ${shellQuote(order.source.branch)}
cd "\$work/code"
commit=\$(git rev-parse HEAD)
[ "\$commit" = ${shellQuote(order.commit)} ] || stop "The code has changed since it was checked. Check it again."
echo "Commit \$(git rev-parse --short HEAD), \$(git ls-files | wc -l | tr -d ' ') files"
# The files must be readable for the programs in the images.
chmod -R u=rwX,go=rX .
build() {
  local name=\$1 image=\$2 folder=\$3 file=\$4
  cd "\$work/code/\$folder"
  if [ "\$file" != Dockerfile ] && [ ! -e .dockerignore ]; then
    printf '%s\\n' .git .env node_modules > .dockerignore
    chmod 644 .dockerignore
  fi
  if ! timeout 3600 docker build -t "\$image" -f "\$file" . 2>&1 | plain | tee "\$work/said"; then
    if grep -Eqi 'exit code: 137|returned a non-zero code: 137|signal: killed|cannot allocate memory|out of memory|java heap space' "\$work/said"; then
      stop "The server ran out of memory while building \$name. The Package Installer can add swap to it."
    fi
    if grep -qi 'no space left' "\$work/said"; then stop "The disk of the server is full."; fi
    stop "\$name could not be built, so nothing was pushed. The output shows why, mostly in its last lines."
  fi
  built+=("\$image")
}
''');
  }
  for (final (i, service) in order.built.indexed) {
    text.write('\n${step(buildStepOf(service))}\n');
    final file = service.dockerfile;
    if (file != null) {
      text.write("printf '%s' '${encodeText(file)}' | base64 -d > "
          '"\$work/Dockerfile$i"\n');
    }
    text.write('build ${shellQuote(service.name)} '
        '${shellQuote(service.fullImage)} ${shellQuote(service.folder)} '
        '${file == null ? 'Dockerfile' : '"\$work/Dockerfile$i"'}\n');
  }
  if (order.isTested) {
    text.write('''

${step(stackTestStep)}
mkdir "\$work/test"
if [ -d "\$group" ]; then cp "\$group"/*.env "\$work/test/" 2>/dev/null || true; fi
write_settings "\$work/test"
printf '%s' '${encodeText(composeFile(order, isTest: true))}' | base64 -d > "\$work/test/compose.yaml"
trial 120 down -v --remove-orphans >/dev/null || true
testing=yes
trial 900 up -d | plain | tee "\$work/said" || explain trial
echo "Started them, waiting for an answer"
wait_for_all trial
trial 120 down -v --remove-orphans >/dev/null || true
testing=
''');
  }
  if (order.built.isNotEmpty) {
    text.write('\n${step(_pushStep)}\n');
    for (final service in order.built) {
      text.write('''
if ! docker push ${shellQuote(service.fullImage)} 2>&1 | plain | tee "\$work/said"; then
  if grep -Eqi 'unauthorized|denied|forbidden|authentication required|insufficient' "\$work/said"; then
    refuse "This login may not push to ${service.image}. Create this repository at $registry and give the login Write permission."
  fi
  stop "The image of ${service.name} could not be pushed. See the lines above."
fi
built=("\${built[@]:1}")
echo "Pushed ${service.fullImage}"
echo "$resultMarker$stackPushedResult${service.name}|${service.version}"
''');
    }
  }
  if (order.isDeployed) {
    text.write('''

${step(_startStep)}
mkdir -p "\$group"
chmod 700 $settingsFolder $stacksFolder "\$group"
mkdir "\$work/before"
cp -a "\$group/." "\$work/before/"
changing=yes
write_settings "\$group"
printf '%s' '${encodeText(composeFile(order))}' | base64 -d > "\$group/compose.yaml"
fix_ports "\$group/compose.yaml"
used="\${inside[*]-}"
real 900 up -d --remove-orphans | plain | tee "\$work/said" || explain real

${step(_worksStep)}
wait_for_all real
if [ "\${inside[*]-}" != "\$used" ]; then
  printf '%s' '${encodeText(composeFile(order))}' | base64 -d > "\$group/compose.yaml"
  fix_ports "\$group/compose.yaml"
  real 900 up -d --remove-orphans | plain | tee "\$work/said" || explain real
  wait_for_all real
fi
changing=
real 30 ps --format '{{.Service}}: {{.Status}}' | plain || true
''');
    for (final service in order.services) {
      if (service.serverPort case final port?) {
        final address = '${Uri(
          scheme: 'http',
          host: order.isPublic ? host : '127.0.0.1',
          port: port,
        )}';
        text.write('echo ${shellQuote('$resultMarker$stackAddressResult'
            '${service.name}|$address')}\n');
      }
    }
  }
  return (steps: steps, text: text.toString());
}

const _groupFormat = '{{.Label "com.docker.compose.service"}}|{{.Image}}'
    '|{{.State}}|{{.Status}}|{{.Ports}}';

/// Lists the groups of this app and their containers.
final readGroupsScript = '''
for file in $stacksFolder/*/compose.yaml; do
  [ -f "\$file" ] || continue
  name=\$(basename "\$(dirname "\$file")")
  echo "@group \$name"
  docker ps -a --filter "label=com.docker.compose.project=\$name" --format ${shellQuote('@member $_groupFormat')}
done
''';

/// Starts, stops or removes a group. Its data stays, unless [deletesData].
String controlGroupScript(String name, GroupAction action,
    {bool deletesData = false}) {
  final compose = 'docker compose -p "\$name" --project-directory "\$group" '
      '-f "\$group/compose.yaml"';
  return '''
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin LC_ALL=C
name=${shellQuote(name)}
group=$stacksFolder/\$name
cd "\$group" || exit 1
${switch (action) {
    GroupAction.start => 'timeout 300 $compose up -d',
    GroupAction.stop => 'timeout 300 $compose stop',
    GroupAction.remove => deletesData
        ? 'timeout 300 $compose down -v --remove-orphans && cd / && rm -rf "\$group"'
        : 'timeout 300 $compose down --remove-orphans && rm -f compose.yaml',
  }}
''';
}
