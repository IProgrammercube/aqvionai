import 'package:freezed_annotation/freezed_annotation.dart';

part 'registration.freezed.dart';
part 'registration.g.dart';

enum Plan {
  @JsonValue('TRIAL')
  trial,
  @JsonValue('ENTERPRISE')
  enterprise,
}

/// What can be paid for: Solo by a single user, the others by a company.
enum Tier {
  @JsonValue('SOLO')
  solo('Solo'),
  @JsonValue('ALPHA')
  alpha('Alpha'),
  @JsonValue('BETA')
  beta('Beta'),
  @JsonValue('GAMMA')
  gamma('Gamma');

  const Tier(this.label);

  final String label;
}

/// Role in a company. The one who registered it is its admin.
enum Role {
  @JsonValue('ADMIN')
  admin('Admin'),
  @JsonValue('SUB_ADMIN')
  subAdmin('Sub-admin'),
  @JsonValue('PLATFORM_ENGINEER')
  platformEngineer('Platform Engineer'),
  @JsonValue('READ_WRITE_USER')
  readWriteUser('Read-write User');

  const Role(this.label);

  final String label;
}

/// A new account. Company name, team size, country and tier are for companies
/// only.
/// toString is left out so the password can't be printed by accident.
@Freezed(toStringOverride: false)
abstract class RegistrationRequest with _$RegistrationRequest {
  const factory RegistrationRequest({
    required Plan plan,
    required String name,
    required String email,
    required String password,
    required String termsVersion,
    String? companyName,
    String? website,
    String? teamSize,
    String? country,
    Tier? tier,
  }) = _RegistrationRequest;

  factory RegistrationRequest.fromJson(Map<String, dynamic> json) =>
      _$RegistrationRequestFromJson(json);
}

@freezed
abstract class RegistrationResponse with _$RegistrationResponse {
  const factory RegistrationResponse({
    /// Whether the email address must be confirmed before logging in.
    required bool confirmationRequired,
  }) = _RegistrationResponse;

  factory RegistrationResponse.fromJson(Map<String, dynamic> json) =>
      _$RegistrationResponseFromJson(json);
}

/// The signed-in user and their plan.
@freezed
abstract class Account with _$Account {
  const Account._();

  const factory Account({
    required String username,
    String? name,

    /// Null for an account without a plan, which has no limits.
    Plan? plan,

    /// The company's name, for a company account.
    String? company,

    /// Null for a free trial and an account without a plan.
    Role? role,

    /// What was chosen in the registration, or paid for.
    Tier? tier,

    /// Whether [expiresAt] is the end of paid time.
    @Default(false) bool paid,

    /// Null when there is no limit.
    int? maxServers,

    /// Null when the plan has no end. A paid company stays active for a few
    /// days longer.
    DateTime? expiresAt,

    /// False when the plan has ended.
    required bool active,
  }) = _Account;

  /// Everyone else in a company has to ask its admin.
  bool get canPay => plan != null && (role == null || role == Role.admin);

  bool get canManageUsers => role == Role.admin || role == Role.subAdmin;

  /// Without a role, the servers are the user's own. The backend checks this
  /// too.
  bool get canManageServers => role == null || canManageUsers;

  factory Account.fromJson(Map<String, dynamic> json) =>
      _$AccountFromJson(json);
}
