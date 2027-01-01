import 'package:aqvionai/features/connections/model/connection.dart';

/// How to sign in to the registry of an image.
sealed class LoginChoice {
  const LoginChoice();
}

/// For public images.
class NoLogin extends LoginChoice {
  const NoLogin();
}

class SavedLogin extends LoginChoice {
  const SavedLogin(this.login);

  final SavedConnection login;
}

/// One that the user has just typed. Never log it.
class TypedLogin extends LoginChoice {
  const TypedLogin(
      {required this.username, required this.secret, required this.isSaved});

  final String username;
  final String secret;

  /// Whether to save it once it has worked.
  final bool isSaved;
}

/// What a deployment needs to go on after the registry has refused it.
typedef LoginRequest = ({
  String registry,

  /// The organisation or user that the image belongs to. Empty for images such
  /// as `nginx`.
  String namespace,

  /// Whose login was refused. Null if there was none.
  String? username,
});
