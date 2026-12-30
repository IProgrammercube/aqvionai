import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

/// Lets an admin approve or disapprove a request, or take access away again.
class AccessDecisionButtons extends ConsumerStatefulWidget {
  const AccessDecisionButtons(this.request, {super.key});

  final AccessRequest request;

  @override
  ConsumerState<AccessDecisionButtons> createState() =>
      _AccessDecisionButtonsState();
}

class _AccessDecisionButtonsState extends ConsumerState<AccessDecisionButtons> {
  bool _isSaving = false;

  Future<void> _decide({required bool approve}) async {
    final request = widget.request;
    if (request.status == ServerAccess.approved && !await _confirmRemoval()) {
      return;
    }
    if (!mounted) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(accessRequestsProvider.notifier)
          .decide(request, approve: approve);
    } on ApiException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<bool> _confirmRemoval() async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Remove access?"),
          content: Text(
              "${widget.request.userEmail} can't open new connections to "
              "${widget.request.serverName}. Open ones stay until they are "
              "closed."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Remove", style: TextStyle(color: Colors.red)),
            ),
          ],
        ),
      ) ??
      false;

  @override
  Widget build(BuildContext context) {
    final status = widget.request.status;
    return Wrap(
      alignment: WrapAlignment.end,
      spacing: 10,
      runSpacing: 10,
      children: [
        if (status != ServerAccess.declined)
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFB91C1C)),
            onPressed: _isSaving ? null : () => _decide(approve: false),
            child: Text(status == ServerAccess.approved
                ? "Remove access"
                : "Disapprove"),
          ),
        if (status != ServerAccess.approved)
          FilledButton(
            onPressed: _isSaving ? null : () => _decide(approve: true),
            child: const Text("Approve"),
          ),
      ],
    );
  }
}
