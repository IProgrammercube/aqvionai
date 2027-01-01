import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';

/// What [choice] stands for. Null for no login. Never log it.
Future<({String username, String secret})?> openLogin(
    Ref ref, LoginChoice choice) async {
  switch (choice) {
    case NoLogin():
      return null;
    case TypedLogin(:final username, :final secret):
      return (username: username, secret: secret);
    case SavedLogin(:final login):
      try {
        return (
          username: login.username,
          secret: await ref.read(loginSecretProvider)(login),
        );
      } on ApiException catch (e) {
        throw SshException(e.message);
      }
  }
}

/// A saved token must never go to another place. Throws an [SshException] if
/// [choice] was saved for another Git server than that of [address].
void checkGitLogin(String address, LoginChoice choice) {
  if (choice is SavedLogin &&
      hostOf(choice.login.details['address'] ?? '') != hostOf(address)) {
    throw SshException('This login is not for ${hostOf(address)}. '
        'Choose another one.');
  }
}

/// Saves a Git login that the user typed, once it has worked. Returns the login
/// to use from now on, and what became of it.
Future<({LoginChoice login, String note})> saveGitLogin(
    Ref ref, String address, String branch, TypedLogin typed) async {
  final host = hostOf(address);
  try {
    final logins = (await ref.read(connectionsViewModelProvider.future))
        .ofKind(ConnectionKind.git);
    final earlier = logins
        .where((login) =>
            login.username == typed.username &&
            hostOf(login.details['address'] ?? '') == host)
        .firstOrNull;
    final taken = {for (final login in logins) login.name.toLowerCase()};
    var name = typed.username;
    for (var i = 2; taken.contains(name.toLowerCase()); i++) {
      name = '${typed.username} $i';
    }
    final saved = await ref.read(connectionsViewModelProvider.notifier).save(
        ConnectionKind.git,
        earlier?.id,
        earlier?.name ?? name,
        earlier?.details ??
            {
              'provider': const {
                    'github.com': 'GitHub',
                    'gitlab.com': 'GitLab',
                    'bitbucket.org': 'Bitbucket',
                  }[host] ??
                  'Other',
              'address': address,
              'username': typed.username,
              'branch': branch,
            },
        typed.secret);
    return (
      login: SavedLogin(saved),
      note: earlier == null
          ? 'The Git login is saved as "${saved.name}".'
          : 'The new token of "${saved.name}" is saved.',
    );
  } on ApiException catch (e) {
    return (
      login: typed,
      note: 'The Git login works, but could not be saved: ${e.message}',
    );
  }
}

/// The same for the registry of [image].
Future<({LoginChoice login, String note})> saveRegistryLogin(
    Ref ref, String image, TypedLogin typed) async {
  try {
    final saved = await ref
        .read(connectionsViewModelProvider.notifier)
        .saveForRegistry(registryOf(image), namespaceOf(image),
            typed.username, typed.secret);
    return (
      login: SavedLogin(saved),
      note: 'The registry login is saved as "${saved.name}".',
    );
  } on ApiException catch (e) {
    return (
      login: typed,
      note: 'The registry login works, but could not be saved: ${e.message}',
    );
  }
}
