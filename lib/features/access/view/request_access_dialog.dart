import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Asks the organisation's admin for access to a server. Returns true once the
/// request was sent.
class RequestAccessDialog extends ConsumerStatefulWidget {
  const RequestAccessDialog({super.key, required this.server});

  final SavedServer server;

  @override
  ConsumerState<RequestAccessDialog> createState() =>
      _RequestAccessDialogState();
}

class _RequestAccessDialogState extends ConsumerState<RequestAccessDialog> {
  final _formKey = GlobalKey<FormState>();
  final _project = TextEditingController();
  final _reason = TextEditingController();
  bool _isSending = false;
  String? _error;

  @override
  void dispose() {
    _project.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSending = true;
      _error = null;
    });
    try {
      await ref.read(askForAccessProvider)(widget.server.id!,
          projectName: _project.text.trim(), reason: _reason.text.trim());
      if (mounted) Navigator.pop(context, true);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _isSending = false;
        _error = e.message;
      });
    }
  }

  static FormFieldValidator<String> _required(String message) =>
      (value) => (value ?? "").trim().isEmpty ? message : null;

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text("Request access"),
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
                  const Text(
                    "Your admin gets this request. You can connect once it is "
                    "approved.",
                    style: TextStyle(color: serversMutedText),
                  ),
                  TextFormField(
                    initialValue: widget.server.name,
                    readOnly: true,
                    decoration: const InputDecoration(
                      labelText: "Server name",
                      prefixIcon: Icon(Icons.dns_outlined),
                    ),
                  ),
                  TextFormField(
                    controller: _project,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [LengthLimitingTextInputFormatter(100)],
                    decoration:
                        const InputDecoration(labelText: "Project name"),
                    validator: _required("Enter the project name"),
                  ),
                  TextFormField(
                    controller: _reason,
                    minLines: 4,
                    maxLines: 6,
                    inputFormatters: [LengthLimitingTextInputFormatter(1000)],
                    decoration: const InputDecoration(
                      labelText: "Why do you need access?",
                      alignLabelWithHint: true,
                    ),
                    validator: _required("Say why you need access"),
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
            onPressed: _isSending ? null : () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: _isSending ? null : _send,
            child: const Text("Send request"),
          ),
        ],
      );
}
