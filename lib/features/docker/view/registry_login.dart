import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Chooses a saved login for a registry, or asks for one. Place it in a [Form]
/// and read [RegistryLoginPickerState.choice] once that is valid.
class RegistryLoginPicker extends ConsumerStatefulWidget {
  const RegistryLoginPicker({
    super.key,
    required this.registry,
    required this.namespace,
    this.earlierUser,
    this.onSavedLogin,
    this.allowsNone = true,
    this.isRefused = false,
    this.refusedUser,
  });

  /// Null while no image is entered, which offers the logins of all registries.
  final String? registry;
  final String namespace;

  /// Whose login was used for this container before.
  final String? earlierUser;

  /// Called when the user chooses a saved login before entering an image.
  final ValueChanged<SavedConnection>? onSavedLogin;

  /// Whether it works without a login, as for public images.
  final bool allowsNone;

  /// Whether the registry has refused the image, with the login of
  /// [refusedUser] or without one.
  final bool isRefused;
  final String? refusedUser;

  @override
  ConsumerState<RegistryLoginPicker> createState() =>
      RegistryLoginPickerState();
}

class RegistryLoginPickerState extends ConsumerState<RegistryLoginPicker> {
  /// Besides the numbers of saved logins.
  static const _none = 0;
  static const _typed = -1;

  late final _username = TextEditingController(text: widget.refusedUser);
  final _secret = TextEditingController();
  bool _isSaved = true;

  /// For which registry the secret was typed. Null if there was no image yet.
  String? _secretFor;

  /// What the user has chosen. Null while the app chooses.
  int? _picked;

  @override
  void didUpdateWidget(RegistryLoginPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.registry == widget.registry) return;
    // A login must never go to another registry than it was entered for.
    if (_secretFor != null && _secretFor != widget.registry) {
      // A field can't be changed while the screen is being built.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _secret.clear();
      });
    }
    if (_picked == _none) _picked = null;
  }

  @override
  void dispose() {
    _username.dispose();
    _secret.dispose();
    super.dispose();
  }

  Connections get _logins =>
      ref.read(connectionsViewModelProvider).value ?? const [];

  /// The saved logins to choose from, without one that was just refused.
  Connections get _offered => [
    for (final login in _logins)
      if (login.hasSecret &&
          login.registry != null &&
          (widget.registry == null || login.registry == widget.registry) &&
          (!widget.isRefused || login.username != widget.refusedUser))
        login,
  ];

  bool get _canSave =>
      ref.read(accountProvider).value?.canManageServers ?? true;

  /// Null if the user must choose.
  int? get _value {
    final offered = _offered;
    final picked = _picked;
    // One that was chosen can have been removed meanwhile.
    if (picked != null &&
        (picked <= _none || offered.any((login) => login.id == picked))) {
      return picked;
    }
    // Most likely its token has changed.
    if (widget.refusedUser != null) return _typed;
    if (offered.isEmpty) {
      return widget.isRefused || !widget.allowsNone ? _typed : _none;
    }
    final registry = widget.registry;
    if (registry == null) return null;
    final earlier = widget.earlierUser;
    return ((earlier == null ? null : offered.withUser(registry, earlier)) ??
            offered.bestFor(registry, widget.namespace))
        ?.id;
  }

  LoginChoice get choice => switch (_value) {
    _none || null => const NoLogin(),
    _typed => TypedLogin(
      username: _username.text.trim(),
      secret: _secret.text.trim(),
      isSaved: _isSaved && _canSave,
    ),
    final id => SavedLogin(_logins.firstWhere((login) => login.id == id)),
  };

  /// Forgets what was typed.
  void clear() {
    _secret.clear();
    setState(() => _picked = null);
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Fill in this field' : null;

  @override
  Widget build(BuildContext context) {
    ref.watch(connectionsViewModelProvider);
    ref.watch(accountProvider);
    final registry = widget.registry;
    final saved = _offered;
    final value = _value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        if (saved.isNotEmpty && (value == null || value <= _none))
          Text(
            'You already have ${saved.length == 1 ? 'a saved login' : '${saved.length} saved logins'}'
            '${registry == null ? '' : ' for $registry'}'
            '. Select ${saved.length == 1 ? 'it' : 'one'} in the list, or '
            'enter another.',
            style: const TextStyle(color: installerMuted, fontSize: 13),
          ),
        DropdownButtonFormField<int>(
          // Built anew when the app chooses another one.
          key: ValueKey((widget.registry, value, saved.length)),
          initialValue: value,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: registry == null
                ? 'Registry login'
                : 'Login for $registry',
          ),
          hint: const Text('Select a username'),
          items: [
            for (final login in saved)
              DropdownMenuItem(
                value: login.id,
                child: Text(
                  '${login.username} (${login.name})',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            if (widget.allowsNone &&
                (!widget.isRefused || widget.refusedUser != null))
              const DropdownMenuItem(
                value: _none,
                child: Text('No login (public image)'),
              ),
            const DropdownMenuItem(
              value: _typed,
              child: Text('Enter another login'),
            ),
          ],
          onChanged: (value) {
            setState(() => _picked = value);
            final login = saved.where((login) => login.id == value).firstOrNull;
            if (registry == null && login != null) {
              widget.onSavedLogin?.call(login);
            }
          },
          validator: (value) => value == null ? 'Select a login' : null,
        ),
        if (value == _typed) ...[
          TextFormField(
            controller: _username,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(
              labelText: 'Username or robot account',
              hintText: 'my-company+deploy',
            ),
            validator: _required,
            onChanged: (_) => setState(() {}),
          ),
          TextFormField(
            controller: _secret,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            decoration: const InputDecoration(labelText: 'Password or token'),
            validator: _required,
            onChanged: (_) => _secretFor = registry,
          ),
          if (_canSave)
            CheckboxListTile(
              value: _isSaved,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text('Save it for next time'),
              subtitle: Text(switch (registry == null
                  ? null
                  : _logins.withUser(registry, _username.text.trim())) {
                final login? =>
                  'Replaces the token of "${login.name}" once '
                      'it has worked.',
                null => 'Under Jenkins & Connections, once it has worked.',
              }),
              onChanged: (value) => setState(() => _isSaved = value!),
            )
          else
            const Text(
              'Used this time only.',
              style: TextStyle(color: installerMuted, fontSize: 13),
            ),
        ],
      ],
    );
  }
}

/// Asks for another login after the registry has refused one. [onContinue]
/// returns whether the deployment has started again.
class LoginRequestForm extends StatefulWidget {
  const LoginRequestForm({
    super.key,
    required this.request,
    required this.isEnabled,
    required this.onContinue,
  });

  final LoginRequest request;
  final bool isEnabled;
  final Future<bool> Function(LoginChoice choice) onContinue;

  @override
  State<LoginRequestForm> createState() => _LoginRequestFormState();
}

class _LoginRequestFormState extends State<LoginRequestForm> {
  final _form = GlobalKey<FormState>();
  final _picker = GlobalKey<RegistryLoginPickerState>();
  bool _isStarting = false;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _isStarting = true);
    await widget.onContinue(_picker.currentState!.choice);
    if (mounted) setState(() => _isStarting = false);
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _form,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 14,
      children: [
        RegistryLoginPicker(
          key: _picker,
          registry: widget.request.registry,
          namespace: widget.request.namespace,
          isRefused: true,
          refusedUser: widget.request.username,
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: widget.isEnabled && !_isStarting ? _submit : null,
            child: const Text('Continue'),
          ),
        ),
      ],
    ),
  );
}
