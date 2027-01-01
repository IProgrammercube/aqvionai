import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// What the user has chosen in [GitLoginFields]. Belongs to the page, so that it
/// stays while the fields are not shown.
class GitLoginInput {
  /// Besides the numbers of saved logins.
  static const none = 0;
  static const typed = -1;

  int? picked;
  final username = TextEditingController();
  final token = TextEditingController();
  bool isSaved = true;

  void dispose() {
    username.dispose();
    token.dispose();
  }

  static List<SavedConnection> _offered(WidgetRef ref) => [
        for (final login in (ref.read(connectionsViewModelProvider).value ??
                const <SavedConnection>[])
            .ofKind(ConnectionKind.git))
          if (login.hasSecret) login,
      ];

  /// Without saved logins, most likely the repository is public.
  int? _value(WidgetRef ref) {
    final logins = _offered(ref);
    final picked = this.picked;
    if (picked != null &&
        (picked <= none || logins.any((login) => login.id == picked))) {
      return picked;
    }
    return logins.isEmpty ? none : null;
  }

  LoginChoice choice(WidgetRef ref) => switch (_value(ref)) {
        none || null => const NoLogin(),
        typed => TypedLogin(
            username: username.text.trim(),
            secret: token.text.trim(),
            isSaved: isSaved && _canManage(ref),
          ),
        final id =>
          SavedLogin(_offered(ref).firstWhere((login) => login.id == id)),
      };
}

bool _canManage(WidgetRef ref) =>
    ref.read(accountProvider).value?.canManageServers ?? true;

/// Chooses a saved login for Git, or asks for one. Place it in a [Form].
class GitLoginFields extends ConsumerStatefulWidget {
  const GitLoginFields({super.key, required this.input, required this.onSaved});

  final GitLoginInput input;

  /// Called when the user chooses a saved login.
  final ValueChanged<SavedConnection> onSaved;

  @override
  ConsumerState<GitLoginFields> createState() => _GitLoginFieldsState();
}

class _GitLoginFieldsState extends ConsumerState<GitLoginFields> {
  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Fill in this field' : null;

  @override
  Widget build(BuildContext context) {
    ref.watch(connectionsViewModelProvider);
    ref.watch(accountProvider);
    final input = widget.input;
    final logins = GitLoginInput._offered(ref);
    final value = input._value(ref);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        DropdownButtonFormField<int>(
          key: ValueKey((value, logins.length)),
          initialValue: value,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Git login'),
          hint: const Text('Select a username'),
          items: [
            for (final login in logins)
              DropdownMenuItem(
                value: login.id,
                child: Text('${login.username} (${login.name})',
                    overflow: TextOverflow.ellipsis),
              ),
            const DropdownMenuItem(
                value: GitLoginInput.none,
                child: Text('No login (public repository)')),
            const DropdownMenuItem(
                value: GitLoginInput.typed, child: Text('Enter another login')),
          ],
          onChanged: (id) {
            setState(() => input.picked = id);
            final login = logins.where((login) => login.id == id).firstOrNull;
            if (login != null) widget.onSaved(login);
          },
          validator: (value) => value == null ? 'Select a login' : null,
        ),
        if (value == GitLoginInput.typed) ...[
          FieldPair(
            TextFormField(
              controller: input.username,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(labelText: 'Username'),
              validator: _required,
            ),
            TextFormField(
              controller: input.token,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                  labelText: 'Access token', helperText: 'Not your password'),
              validator: _required,
            ),
          ),
          if (_canManage(ref))
            Material(
              color: Colors.transparent,
              child: CheckboxListTile(
                value: input.isSaved,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Save it for next time'),
                subtitle: const Text(
                    'Under Jenkins & Connections, once it has worked.'),
                onChanged: (value) => setState(() => input.isSaved = value!),
              ),
            ),
        ],
      ],
    );
  }
}
