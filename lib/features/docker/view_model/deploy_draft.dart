import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Where to run an image at once, without asking again.
typedef DeployTarget = ({int port, bool isPublic});

/// An image that was just built, to be deployed on a server.
typedef DeployDraft = ({
  int serverId,
  String name,
  String image,
  String version,
  int containerPort,

  /// Whose saved login fits.
  String? username,

  /// Null if the user still decides in the form.
  DeployTarget? target,

  /// The container that the user has already agreed to update.
  String? updates,
});

/// Hands an image over to Simple Deploy, which fills in its form with it.
class DeployDraftHolder extends Notifier<DeployDraft?> {
  @override
  DeployDraft? build() => null;

  void offer(DeployDraft draft) => state = draft;

  void clear() => state = null;
}

final deployDraftProvider =
    NotifierProvider<DeployDraftHolder, DeployDraft?>(DeployDraftHolder.new);
