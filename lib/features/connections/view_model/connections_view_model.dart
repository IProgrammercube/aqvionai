import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/connections/data/connections_repository.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/installer/model/jenkins_setup.dart';

typedef Connections = Map<ConnectionKind, SavedConnection>;

/// The saved connections, without passwords and tokens. All methods throw an
/// ApiException if they fail.
class ConnectionsViewModel extends AsyncNotifier<Connections> {
  @override
  Future<Connections> build() async => {
        for (final connection
            in await ref.watch(connectionsRepositoryProvider).list())
          connection.kind: connection,
      };

  Future<void> save(ConnectionKind kind, Map<String, String> details,
      String secret) async {
    final saved = await ref
        .read(connectionsRepositoryProvider)
        .save(kind, details, secret);
    if (ref.mounted) state = AsyncData({...?state.value, kind: saved});
  }

  Future<void> remove(ConnectionKind kind) async {
    await ref.read(connectionsRepositoryProvider).delete(kind);
    if (ref.mounted) state = AsyncData({...?state.value}..remove(kind));
  }

  /// Collects what the Jenkins at [host] gets from [kinds]. [newPassword] is
  /// for its user, unless the user has chosen an own one.
  Future<JenkinsSetup> jenkinsSetup(
      String host, List<ConnectionKind> kinds, String newPassword) async {
    final saved = state.value ?? const {};
    final repository = ref.read(connectionsRepositoryProvider);
    JenkinsUser? user;
    ({String address, String branch})? code;
    final logins = <JenkinsLogin>[];
    final variables = <String, String>{};
    for (final kind in kinds) {
      final SavedConnection(:details, :hasSecret) = saved[kind]!;
      final secret = hasSecret ? await repository.secret(kind) : newPassword;
      if (kind == ConnectionKind.jenkins) {
        user = JenkinsUser(
          name: details['username']!,
          email: details['email']!,
          port: int.parse(details['port']!),
          password: secret,
          replacesPassword: hasSecret,
        );
        continue;
      }
      logins.add(JenkinsLogin(
        id: '${kind.name}-login',
        label: kind.label,
        username: details[kind == ConnectionKind.quay ? 'robot' : 'username']!,
        secret: secret,
      ));
      switch (kind) {
        case ConnectionKind.git:
          code = (address: details['address']!, branch: details['branch']!);
        case ConnectionKind.jfrog:
          variables['JFROG_URL'] = details['address']!;
          variables['JFROG_REPOSITORY'] = details['repository']!;
        case ConnectionKind.docker:
          variables['DOCKER_REGISTRY'] = details['address']!;
          variables['DOCKER_NAMESPACE'] = details['namespace']!;
        case ConnectionKind.quay:
          variables['QUAY_REGISTRY'] = details['address']!;
          variables['QUAY_NAMESPACE'] = details['organisation']!;
        case ConnectionKind.jenkins:
      }
    }
    return JenkinsSetup(
      host: host,
      user: user,
      logins: logins,
      variables: variables,
      repository: code,
    );
  }

  /// Tries a login without saving it.
  Future<ConnectionTest> test(ConnectionKind kind, Map<String, String> details,
          String secret) =>
      ref.read(connectionsRepositoryProvider).test(kind, details, secret);
}

/// Without characters that are easily mistaken for each other.
String createStrongPassword() {
  const letters = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghijkmnpqrstuvwxyz23456789';
  final random = Random.secure();
  return [
    for (var i = 0; i < 20; i++) letters[random.nextInt(letters.length)],
  ].join();
}

final connectionsViewModelProvider =
    AsyncNotifierProvider.autoDispose<ConnectionsViewModel, Connections>(
        ConnectionsViewModel.new);

/// Finds the saved login for a registry such as `quay.io`, or null. Throws an
/// ApiException if it can't be fetched. Never show or store the secret.
final registryLoginProvider = Provider<
        Future<({String username, String secret})?> Function(String registry)>(
    (ref) => (registry) async {
          final repository = ref.read(connectionsRepositoryProvider);
          for (final SavedConnection(:kind, :details, :hasSecret)
              in await repository.list()) {
            final username = switch (kind) {
              ConnectionKind.quay => details['robot'],
              ConnectionKind.docker => details['username'],
              _ => null,
            };
            if (username == null ||
                !hasSecret ||
                _registryHost(details['address'] ?? '') != registry) {
              continue;
            }
            return (
              username: username,
              secret: await repository.secret(kind),
            );
          }
          return null;
        });

String _registryHost(String address) {
  final host = address
      .trim()
      .toLowerCase()
      .replaceFirst(RegExp('^https?://'), '')
      .split('/')
      .first;
  return const {'hub.docker.com', 'index.docker.io', 'registry-1.docker.io'}
          .contains(host)
      ? 'docker.io'
      : host;
}
