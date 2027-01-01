import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/connections/data/connections_repository.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/installer/model/jenkins_setup.dart';

/// The saved logins, in the order in which they were added.
typedef Connections = List<SavedConnection>;

extension ConnectionsOfKind on Connections {
  List<SavedConnection> ofKind(ConnectionKind kind) =>
      [for (final login in this) if (login.kind == kind) login];

  /// There is only one.
  SavedConnection? get jenkinsUser => ofKind(ConnectionKind.jenkins).firstOrNull;

  /// The logins for a registry such as `quay.io`.
  List<SavedConnection> forRegistry(String registry) => [
        for (final login in this)
          if (login.hasSecret && login.registry == registry) login,
      ];

  /// The login that fits an image of [namespace] at [registry], or null if that
  /// is not clear.
  SavedConnection? bestFor(String registry, String namespace) {
    final logins = forRegistry(registry);
    return logins.where((login) => login.namespace == namespace).firstOrNull ??
        (logins.length == 1 ? logins.single : null);
  }

  /// The login of [username] at [registry].
  SavedConnection? withUser(String registry, String username) =>
      forRegistry(registry)
          .where((login) => login.username == username)
          .firstOrNull;

  /// The name of a login's credential in Jenkins. It stays the same as long as
  /// the login keeps its name, so jobs can rely on it.
  String jenkinsId(SavedConnection login) {
    String plain(SavedConnection login) {
      final name = login.name
          .toLowerCase()
          .replaceAll(RegExp('[^a-z0-9]+'), '-')
          .replaceAll(RegExp(r'^-+|-+$'), '');
      return login.name == login.kind.label
          ? '${login.kind.name}-login'
          : '${login.kind.name}-${name.isEmpty ? login.id : name}';
    }

    final id = plain(login);
    final isTaken = any((other) => other.id < login.id && plain(other) == id);
    return isTaken ? '$id-${login.id}' : id;
  }
}

/// The saved logins, without passwords and tokens. All methods throw an
/// ApiException if they fail.
class ConnectionsViewModel extends AsyncNotifier<Connections> {
  @override
  Future<Connections> build() =>
      ref.watch(connectionsRepositoryProvider).list();

  /// Without an [id], a new one is added.
  Future<SavedConnection> save(ConnectionKind kind, int? id, String name,
      Map<String, String> details, String secret) async {
    final saved = await ref
        .read(connectionsRepositoryProvider)
        .save(kind, id, name, details, secret);
    if (ref.mounted) {
      final logins = state.value ?? const [];
      state = AsyncData(logins.any((login) => login.id == saved.id)
          ? [for (final login in logins) login.id == saved.id ? saved : login]
          : [...logins, saved]);
    }
    return saved;
  }

  /// Saves a login that has worked at [registry] for images of [namespace]. If
  /// there is one of this user, it gets the new [secret].
  Future<SavedConnection> saveForRegistry(String registry, String namespace,
      String username, String secret) async {
    final logins = await future;
    if (logins.withUser(registry, username) case final saved?) {
      return save(saved.kind, saved.id, saved.name, saved.details, secret);
    }
    final isRobot = registry == 'quay.io' && username.contains('+');
    final kind = isRobot ? ConnectionKind.quay : ConnectionKind.docker;
    final base = namespace.isEmpty ? username : namespace;
    final taken = {
      for (final login in logins.ofKind(kind)) login.name.toLowerCase(),
    };
    var name = base;
    for (var i = 2; taken.contains(name.toLowerCase()); i++) {
      name = '$base $i';
    }
    return save(
        kind,
        null,
        name,
        isRobot
            ? {
                'address': registry,
                'organisation': username.split('+').first,
                'robot': username,
              }
            : {'address': registry, 'username': username, 'namespace': base},
        secret);
  }

  Future<void> remove(SavedConnection login) async {
    await ref.read(connectionsRepositoryProvider).delete(login.kind, login.id);
    if (ref.mounted) {
      state = AsyncData([
        for (final other in state.value ?? const <SavedConnection>[])
          if (other.id != login.id) other,
      ]);
    }
  }

  /// Collects what the Jenkins at [host] gets from [chosen]. [newPassword] is
  /// for its user, unless the user has chosen an own one.
  Future<JenkinsSetup> jenkinsSetup(
      String host, List<SavedConnection> chosen, String newPassword) async {
    final all = state.value ?? chosen;
    final repository = ref.read(connectionsRepositoryProvider);
    JenkinsUser? user;
    ({String address, String branch, String login})? code;
    final logins = <JenkinsLogin>[];
    final variables = <String, String>{};
    for (final login in chosen) {
      final SavedConnection(:kind, :details, :hasSecret) = login;
      final secret = hasSecret ? await repository.secret(login) : newPassword;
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
      final id = all.jenkinsId(login);
      // The first of each kind has the plain variables, each further one has
      // its name in them.
      final isFirst = chosen.ofKind(kind).first.id == login.id;
      final ending = isFirst
          ? ''
          : '_${id.substring(kind.name.length + 1).replaceAll('-', '_').toUpperCase()}';
      logins.add(JenkinsLogin(
        id: id,
        label: login.name == kind.label
            ? kind.label
            : '${kind.label} ${login.name}',
        username: login.username,
        secret: secret,
      ));
      switch (kind) {
        case ConnectionKind.git:
          code ??= (
            address: details['address']!,
            branch: details['branch']!,
            login: id,
          );
        case ConnectionKind.jfrog:
          variables['JFROG_URL$ending'] = details['address']!;
          variables['JFROG_REPOSITORY$ending'] = details['repository']!;
        case ConnectionKind.docker:
          variables['DOCKER_REGISTRY$ending'] = details['address']!;
          variables['DOCKER_NAMESPACE$ending'] = details['namespace']!;
        case ConnectionKind.quay:
          variables['QUAY_REGISTRY$ending'] = details['address']!;
          variables['QUAY_NAMESPACE$ending'] = details['organisation']!;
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

  /// Tries a login without saving it. [id] is the login whose stored secret is
  /// used if [secret] is empty.
  Future<ConnectionTest> test(ConnectionKind kind, int? id,
          Map<String, String> details, String secret) =>
      ref.read(connectionsRepositoryProvider).test(kind, id, details, secret);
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

/// Fetches the password or token of a login, to use it on a server. Throws an
/// ApiException if it can't. Never show or store it.
final loginSecretProvider =
    Provider<Future<String> Function(SavedConnection login)>((ref) =>
        (login) => ref.read(connectionsRepositoryProvider).secret(login));
