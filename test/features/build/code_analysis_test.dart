import 'package:flutter_test/flutter_test.dart';

import 'package:aqvionai/features/build/data/build_scripts.dart';
import 'package:aqvionai/features/build/data/code_analysis.dart';
import 'package:aqvionai/features/build/model/build.dart';

void main() {
  CodeAnalysis look(Map<String, String> files) =>
      analyseCode(files.keys.toList(), files);

  test('knows the usual kinds of programs', () {
    for (final (files, kind, port, line) in [
      (
        {'pom.xml': 'spring-boot <java.version>21</java.version>'},
        'Java 21 with Spring Boot, built by Maven',
        8080,
        'FROM maven:3.9-eclipse-temurin-21 AS build'
      ),
      (
        {
          'pom.xml': '<maven.compiler.source>1.8</maven.compiler.source>',
          'src/main/resources/application.yml':
              'spring:\n  a: b\nserver:\n  address: x\n  port: 9090\n',
        },
        'Java 8, built by Maven',
        9090,
        'EXPOSE 9090'
      ),
      (
        {
          'build.gradle': "id 'org.springframework.boot'\n"
              'languageVersion = JavaLanguageVersion.of(25)'
        },
        'Java 25 with Spring Boot, built by Gradle',
        8080,
        'FROM gradle:9-jdk25 AS build'
      ),
      (
        {
          'package.json': '{"scripts":{"start":"node a"},'
              '"dependencies":{"express":"1"},"engines":{"node":"22.x"}}',
          'package-lock.json': '',
        },
        'Node.js 22 with Express',
        3000,
        'RUN npm ci'
      ),
      (
        {
          'package.json':
              '{"scripts":{"build":"vite build"},"devDependencies":{"vite":"7"}}'
        },
        'Node.js 24 with Vite, a website',
        80,
        'COPY --from=build /app/dist /usr/share/nginx/html'
      ),
      (
        {'requirements.txt': 'FastAPI\nuvicorn', 'main.py': ''},
        'Python with FastAPI',
        8000,
        'CMD ["uvicorn","main:app","--host","0.0.0.0","--port","8000"]'
      ),
      ({'go.mod': 'go 1.25', 'main.go': ''}, 'Go', 8080, 'FROM golang:1.26 AS build'),
      (
        {'Shop.csproj': '<TargetFramework>net9.0</TargetFramework>'},
        '.NET 9',
        8080,
        'ENTRYPOINT ["dotnet","Shop.dll"]'
      ),
      ({'index.html': ''}, 'Website of ready files, without a program', 80, 'EXPOSE 80'),
    ]) {
      final found = look(files);
      expect((found.kind, found.port), (kind, port));
      expect(found.dockerfile!.split('\n'), contains(line));
      expect(dockerfileProblem(found.dockerfile!), isNull);
      expect(exposedPort(found.dockerfile!), port);
    }
    expect(look({'readme.txt': ''}).dockerfile, isNull);
    expect(look({'package.json': 'broken'}).kind, 'Node.js 24');
  });

  test('checks what the user enters', () {
    expect(cleanAddress('https://github.com/co/shop/tree/dev?x=1'),
        'https://github.com/co/shop');
    expect(addressProblem('https://github.com/co/shop.git'), isNull);
    for (final bad in [
      'http://github.com/co/shop',
      'https://me:token@github.com/co/shop',
      'https://github.com/co',
      r'https://github.com/co/$(id)',
      'git@github.com:co/shop.git',
    ]) {
      expect(addressProblem(bad), isNotNull, reason: bad);
    }
    expect(repositoryName('https://github.com/co/My_Shop.git'), 'my_shop');
    expect(branchProblem('--upload-pack=x'), isNotNull);
    expect(branchProblem('feature/a-1'), isNull);
    expect(folderProblem('../etc'), isNotNull);
    expect(folderProblem('apps/backend'), isNull);
  });

  test('keeps what comes from outside harmless in the script', () {
    const source =
        (address: "https://h.example/a/b'; id", branch: 'main', folder: '');
    final script = buildScript((
      source: source,
      commit: 'c',
      branch: 'main',
      dockerfile: "FROM x\nEND\n'; id",
      image: 'co/shop',
      version: 'latest',
      port: 80,
      isTested: false,
    ), (username: 'u', secret: "t'1"), (username: 'r', secret: 's'));
    expect(script.text, contains(r"address='https://h.example/a/b'\''; id'"));
    expect(script.text, contains(r"'t'\''1'"));
    expect(script.text, isNot(contains('; id\n')));
    expect(script.steps, isNot(contains('Test the image')));
    expect(script.text, isNot(contains('manifest inspect')),
        reason: 'latest is meant to be replaced');
  });
}
