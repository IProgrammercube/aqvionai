import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/team/model/team_member.dart';
import 'package:aqvionai/features/team/view_model/team_view_model.dart';

const _roles = {
  Role.subAdmin: "Adds servers and users, except other sub-admins",
  Role.platformEngineer: "Works on all servers of the organisation",
  Role.readWriteUser: "Works on all servers of the organisation",
};

/// Adds a user to the organisation. Returns the new user's email address.
class AddMemberDialog extends ConsumerStatefulWidget {
  const AddMemberDialog({super.key, required this.account});

  /// The signed-in admin or sub-admin.
  final Account account;

  @override
  ConsumerState<AddMemberDialog> createState() => _AddMemberDialogState();
}

class _AddMemberDialogState extends ConsumerState<AddMemberDialog> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  Role _role = Role.platformEngineer;
  bool _showPassword = false;
  bool _isSaving = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_name, _email, _password]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    final email = _email.text.trim();
    try {
      await ref.read(teamViewModelProvider.notifier).add(NewTeamMember(
            name: _name.text.trim(),
            email: email,
            password: _password.text,
            role: _role,
          ));
      if (mounted) Navigator.pop(context, email);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSaving = false;
        _error = e.fieldErrors.isEmpty
            ? e.message
            : [for (final MapEntry(:key, :value) in e.fieldErrors.entries)
                "$key $value"].join("\n");
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // A sub-admin can't add another one.
    final roles = [
      for (final role in _roles.keys)
        if (role != Role.subAdmin || widget.account.role == Role.admin) role,
    ];
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text("Add user"),
      content: SizedBox(
        width: 460,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: [
                // Room for the first label, which sits on the field's edge.
                const SizedBox.shrink(),
                TextFormField(
                  initialValue: widget.account.company,
                  readOnly: true,
                  decoration: const InputDecoration(
                    labelText: "Organisation",
                    helperText: "The user will belong to this organisation",
                    prefixIcon: Icon(Icons.apartment_rounded),
                  ),
                ),
                TextFormField(
                  controller: _name,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: "Name"),
                  validator: (value) =>
                      (value ?? "").trim().isEmpty ? "Enter the name" : null,
                ),
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: "Email"),
                  // The backend checks the address itself.
                  validator: (value) => (value ?? "").contains("@")
                      ? null
                      : "Enter a valid email address",
                ),
                TextFormField(
                  controller: _password,
                  obscureText: !_showPassword,
                  decoration: InputDecoration(
                    labelText: "Password",
                    helperText: "Give it to the user yourself",
                    suffixIcon: IconButton(
                      icon: Icon(_showPassword
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined),
                      tooltip:
                          _showPassword ? "Hide password" : "Show password",
                      onPressed: () =>
                          setState(() => _showPassword = !_showPassword),
                    ),
                  ),
                  validator: (value) =>
                      (value ?? "").isEmpty ? "Enter a password" : null,
                ),
                const Text("Role",
                    style: TextStyle(
                        color: serversText, fontWeight: FontWeight.w600)),
                RadioGroup<Role>(
                  groupValue: _role,
                  onChanged: (role) => setState(() => _role = role!),
                  child: Column(
                    children: [
                      for (final role in roles)
                        RadioListTile<Role>(
                          value: role,
                          contentPadding: EdgeInsets.zero,
                          title: Text(role.label),
                          subtitle: Text(_roles[role]!),
                        ),
                    ],
                  ),
                ),
                if (_error case final error?)
                  Text(error,
                      style: TextStyle(
                          color: serversTheme.colorScheme.error)),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text("Cancel"),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: const Text("Add user"),
        ),
      ],
    );
  }
}
