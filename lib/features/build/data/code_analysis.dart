import 'dart:convert';

/// The files whose contents tell what kind of program it is.
const filesToRead = [
  'Dockerfile',
  'pom.xml',
  'build.gradle',
  'build.gradle.kts',
  'package.json',
  'requirements.txt',
  'pyproject.toml',
  'go.mod',
  'src/main/resources/application.properties',
  'src/main/resources/application.yml',
  'src/main/resources/application.yaml',
];

/// What kind of program it is, and how it can be packed. All are null if that
/// is not known.
typedef CodeAnalysis = ({
  String? kind,
  String? dockerfile,
  int? port,
  List<String> warnings,
});

/// Looks at the names of all [files] and the [contents] of some.
CodeAnalysis analyseCode(List<String> files, Map<String, String> contents) {
  final names = files.toSet();
  if (names.contains('pom.xml')) return _maven(contents);
  if (names.contains('build.gradle') || names.contains('build.gradle.kts')) {
    return _gradle(names, contents);
  }
  if (names.contains('package.json')) return _node(names, contents);
  if (names.contains('go.mod')) return _go(names);
  if (names.contains('requirements.txt') ||
      names.contains('pyproject.toml') ||
      names.contains('manage.py')) {
    return _python(names, contents);
  }
  final project = files
      .where((f) => f.endsWith('.csproj') && !f.contains('/'))
      .firstOrNull;
  if (project != null) return _dotnet(project, contents[project] ?? '');
  if (names.contains('index.html')) {
    return (
      kind: 'Website of ready files, without a program',
      dockerfile: 'FROM nginx:1-alpine\n'
          'COPY . /usr/share/nginx/html\n'
          'EXPOSE 80\n',
      port: 80,
      warnings: const [],
    );
  }
  return (kind: null, dockerfile: null, port: null, warnings: const []);
}

const _javaVersions = [8, 11, 17, 21, 25];

/// The version that is asked for, or the next one that there are images for.
int _java(String? asked) {
  final version = int.tryParse(asked ?? '') ?? 21;
  return _javaVersions.firstWhere((v) => v >= version,
      orElse: () => _javaVersions.last);
}

int? _springPort(Map<String, String> contents) {
  const folder = 'src/main/resources/application';
  // Also such as ${PORT:8080}.
  const number = r'(?:\$\{[^:}]*:)?(\d+)';
  final match = RegExp('^[ \\t]*server\\.port[ \\t]*[=:][ \\t]*$number',
              multiLine: true)
          .firstMatch(contents['$folder.properties'] ?? '') ??
      RegExp('^server:[^\\n]*\\n(?:[ \\t]+[^\\n]*\\n)*?[ \\t]+port:[ \\t]*$number',
              multiLine: true)
          .firstMatch(contents['$folder.yml'] ?? contents['$folder.yaml'] ?? '');
  return int.tryParse(match?.group(1) ?? '');
}

const _noMainProgram =
    'This does not look like Spring Boot. Its .jar file must be one that can '
    'be started on its own.';

CodeAnalysis _maven(Map<String, String> contents) {
  final pom = contents['pom.xml'] ?? '';
  final java = _java(RegExp(
          r'<(?:java\.version|maven\.compiler\.(?:release|source|target)|release)>'
          r'\s*(?:1\.)?(\d+)')
      .firstMatch(pom)
      ?.group(1));
  final isSpring = pom.contains('spring-boot');
  final port = _springPort(contents) ?? 8080;
  return (
    kind: 'Java $java${isSpring ? ' with Spring Boot' : ''}, built by Maven',
    port: port,
    dockerfile: _javaFile(java, port,
        build: 'FROM maven:3.9-eclipse-temurin-$java AS build\n'
            'WORKDIR /app\n'
            'COPY . .\n'
            'RUN mvn -B -ntp -DskipTests package\n',
        jar: 'target/*.jar'),
    warnings: [
      if (!isSpring) _noMainProgram,
      if (pom.contains('<modules>'))
        'This project has several parts. Enter the folder of the one to run, '
            'or change the line COPY --from=build below.',
      if (RegExp(r'<packaging>\s*war').hasMatch(pom))
        'It is packed as a .war file, so change .jar to .war below.',
    ],
  );
}

CodeAnalysis _gradle(Set<String> names, Map<String, String> contents) {
  final file = contents['build.gradle'] ?? contents['build.gradle.kts'] ?? '';
  final java = _java(RegExp(
          r'(?:JavaLanguageVersion\.of\(|jvmToolchain\(|sourceCompatibility\s*=?\s*'
          r'''(?:JavaVersion\.VERSION_)?['"]?)(?:1[._])?(\d+)''')
      .firstMatch(file)
      ?.group(1));
  final isSpring = file.contains('org.springframework.boot');
  final hasWrapper = names.contains('gradlew') &&
      names.contains('gradle/wrapper/gradle-wrapper.jar');
  final port = _springPort(contents) ?? 8080;
  return (
    kind: 'Java $java${isSpring ? ' with Spring Boot' : ''}, built by Gradle',
    port: port,
    dockerfile: _javaFile(java, port,
        build: 'FROM ${hasWrapper ? 'eclipse-temurin:$java-jdk' : 'gradle:${java > 21 ? 9 : 8}-jdk$java'} AS build\n'
            'WORKDIR /app\n'
            'COPY . .\n'
            'RUN ${hasWrapper ? 'chmod +x gradlew && ./gradlew' : 'gradle'} build -x test --no-daemon \\\n'
            '    && rm -f build/libs/*-plain.jar\n',
        jar: 'build/libs/*.jar'),
    warnings: [if (!isSpring) _noMainProgram],
  );
}

String _javaFile(int java, int port,
        {required String build, required String jar}) =>
    '# Builds the program.\n'
    '$build\n'
    '# Runs it, without the build tools.\n'
    'FROM eclipse-temurin:$java-jre\n'
    'WORKDIR /app\n'
    'RUN useradd --system app\n'
    'COPY --from=build /app/$jar app.jar\n'
    'USER app\n'
    'EXPOSE $port\n'
    'ENTRYPOINT ["java", "-jar", "app.jar"]\n';

CodeAnalysis _node(Set<String> names, Map<String, String> contents) {
  Map<String, dynamic> part(Object? value) =>
      value is Map<String, dynamic> ? value : const {};
  Map<String, dynamic> package;
  try {
    package = part(jsonDecode(contents['package.json'] ?? ''));
  } on FormatException {
    package = const {};
  }
  final scripts = part(package['scripts']);
  final needs = {
    ...part(package['dependencies']),
    ...part(package['devDependencies']),
  }.keys.toSet();
  // An exact version only; "at least" gets the current one.
  final asked = RegExp(r'^[~^]?v?(20|22|24)(\.|$)')
      .firstMatch('${part(package['engines'])['node'] ?? ''}'.trim())
      ?.group(1);
  final image = 'node:${asked ?? 24}-slim';
  final install = names.contains('pnpm-lock.yaml')
      ? 'corepack enable && pnpm install --frozen-lockfile'
      : names.contains('yarn.lock')
          ? 'corepack enable && yarn install --frozen-lockfile'
          : names.contains('package-lock.json')
              ? 'npm ci'
              : 'npm install';
  final framework = const {
    'next': 'Next.js',
    '@nestjs/core': 'NestJS',
    'express': 'Express',
    'vite': 'Vite',
    'react-scripts': 'React',
  }.entries.where((e) => needs.contains(e.key)).firstOrNull?.value;
  final kind = 'Node.js ${asked ?? 24}'
      '${framework == null ? '' : ' with $framework'}';
  final output = needs.contains('react-scripts')
      ? 'build'
      : needs.contains('vite') && framework == 'Vite'
          ? 'dist'
          : null;
  if (output != null && scripts.containsKey('build')) {
    return (
      kind: '$kind, a website',
      port: 80,
      dockerfile: '# Builds the website.\n'
          'FROM $image AS build\n'
          'WORKDIR /app\n'
          'COPY . .\n'
          'RUN $install\n'
          'RUN npm run build\n\n'
          '# Serves its files.\n'
          'FROM nginx:1-alpine\n'
          'COPY --from=build /app/$output /usr/share/nginx/html\n'
          'EXPOSE 80\n',
      warnings: const [],
    );
  }
  final main = '${package['main'] ?? ''}';
  final start = scripts.containsKey('start:prod')
      ? '["npm", "run", "start:prod"]'
      : scripts.containsKey('start')
          ? '["npm", "start"]'
          : jsonEncode(['node', main.isEmpty ? 'index.js' : main]);
  return (
    kind: kind,
    port: 3000,
    dockerfile: 'FROM $image\n'
        'WORKDIR /app\n'
        'COPY . .\n'
        'RUN $install\n'
        '${scripts.containsKey('build') ? 'RUN npm run build\n' : ''}'
        'ENV NODE_ENV=production PORT=3000\n'
        'USER node\n'
        'EXPOSE 3000\n'
        'CMD $start\n',
    warnings: [
      'The port is a guess. If the program uses another one, change it below.',
      if (!scripts.containsKey('start') && !scripts.containsKey('start:prod'))
        'package.json has no "start" script. Check the last line below.',
    ],
  );
}

CodeAnalysis _python(Set<String> names, Map<String, String> contents) {
  final needs =
      '${contents['requirements.txt'] ?? ''}\n${contents['pyproject.toml'] ?? ''}'
          .toLowerCase();
  final module = names.contains('main.py') || !names.contains('app.py')
      ? 'main'
      : 'app';
  final (framework, port, command, warning) = names.contains('manage.py')
      ? (
          'Django',
          8000,
          ['python', 'manage.py', 'runserver', '0.0.0.0:8000'],
          'The suggested start is Django\'s test server. Use gunicorn for '
              'customers.'
        )
      : needs.contains('fastapi')
          ? (
              'FastAPI',
              8000,
              ['uvicorn', '$module:app', '--host', '0.0.0.0', '--port', '8000'],
              needs.contains('uvicorn') || needs.contains('fastapi[standard]')
                  ? null
                  : 'Add uvicorn to the requirements. It starts the program.'
            )
          : needs.contains('flask')
              ? (
                  'Flask',
                  5000,
                  ['flask', '--app', module, 'run', '--host', '0.0.0.0'],
                  'The suggested start is Flask\'s test server. Use gunicorn '
                      'for customers.'
                )
              : (
                  null,
                  8000,
                  ['python', '$module.py'],
                  'The port and the start are guesses. Check them below.'
                );
  return (
    kind: 'Python${framework == null ? '' : ' with $framework'}',
    port: port,
    dockerfile: 'FROM python:3.13-slim\n'
        'WORKDIR /app\n'
        'ENV PYTHONUNBUFFERED=1\n'
        'COPY . .\n'
        '${names.contains('requirements.txt') ? 'RUN pip install --no-cache-dir -r requirements.txt\n' : names.contains('pyproject.toml') ? 'RUN pip install --no-cache-dir .\n' : 'RUN pip install --no-cache-dir django\n'}'
        'RUN useradd --system app && chown -R app /app\n'
        'USER app\n'
        'EXPOSE $port\n'
        'CMD ${jsonEncode(command)}\n',
    warnings: [?warning],
  );
}

CodeAnalysis _go(Set<String> names) => (
      kind: 'Go',
      port: 8080,
      dockerfile: '# Builds the program.\n'
          'FROM golang:1.26 AS build\n'
          'WORKDIR /src\n'
          'COPY . .\n'
          'RUN CGO_ENABLED=0 go build -o /program .\n\n'
          '# Runs it, without the build tools.\n'
          'FROM debian:stable-slim\n'
          'COPY --from=build /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/\n'
          'COPY --from=build /program /program\n'
          'USER nobody\n'
          'EXPOSE 8080\n'
          'ENTRYPOINT ["/program"]\n',
      warnings: [
        'The port is a guess. If the program uses another one, change it below.',
        if (!names.contains('main.go'))
          'There is no main.go at the top. Write its folder in the line with '
              '"go build", such as ./cmd/server.',
      ],
    );

CodeAnalysis _dotnet(String project, String text) {
  final asked = RegExp(r'<TargetFramework>\s*net(8|9|10)\.0').firstMatch(text);
  final version = asked?.group(1) ?? '10';
  final name = project.substring(0, project.length - '.csproj'.length);
  return (
    kind: '.NET $version',
    port: 8080,
    dockerfile: '# Builds the program.\n'
        'FROM mcr.microsoft.com/dotnet/sdk:$version.0 AS build\n'
        'WORKDIR /src\n'
        'COPY . .\n'
        'RUN dotnet publish ${jsonEncode(project)} -c Release -o /out\n\n'
        '# Runs it, without the build tools.\n'
        'FROM mcr.microsoft.com/dotnet/aspnet:$version.0\n'
        'WORKDIR /app\n'
        'COPY --from=build /out .\n'
        'USER app\n'
        'EXPOSE 8080\n'
        'ENTRYPOINT ${jsonEncode(['dotnet', '$name.dll'])}\n',
    warnings: const [],
  );
}
