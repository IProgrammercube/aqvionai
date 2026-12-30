import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Where an admin or sub-admin approves or declines access to servers.
class AccessRequestsScreen extends ConsumerStatefulWidget {
  const AccessRequestsScreen({super.key});

  @override
  ConsumerState<AccessRequestsScreen> createState() =>
      _AccessRequestsScreenState();
}

class _AccessRequestsScreenState extends ConsumerState<AccessRequestsScreen> {
  /// Requests whose decision is being saved.
  final Set<int> _saving = {};

  Future<void> _decide(AccessRequest request, {required bool approve}) async {
    if (request.status == ServerAccess.approved &&
        !await _confirmRemoval(request)) {
      return;
    }
    if (!mounted) return;
    setState(() => _saving.add(request.id));
    try {
      await ref
          .read(accessRequestsProvider.notifier)
          .decide(request, approve: approve);
    } on ApiException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    } finally {
      if (mounted) setState(() => _saving.remove(request.id));
    }
  }

  Future<bool> _confirmRemoval(AccessRequest request) async =>
      await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Remove access?"),
          content: Text("${request.userEmail} can't open new connections to "
              "${request.serverName}. Open ones stay until they are closed."),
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
    final requests = ref.watch(accessRequestsProvider);
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Access requests"),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh",
              onPressed: ref.read(accessRequestsProvider.notifier).refresh,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: switch (requests) {
          AsyncError(:final error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 16,
                  children: [
                    Text(
                      error is ApiException
                          ? error.message
                          : "Something went wrong.",
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 16),
                    ),
                    FilledButton(
                      onPressed: () => ref.invalidate(accessRequestsProvider),
                      child: const Text("Try again"),
                    ),
                  ],
                ),
              ),
            ),
          AsyncValue(value: final requests?) => _list(requests),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _list(List<AccessRequest> requests) {
    final waiting = [
      for (final request in requests)
        if (request.status == ServerAccess.pending) request,
    ];
    final decided = [
      for (final request in requests)
        if (request.status != ServerAccess.pending) request,
    ];
    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const Text(
                "Approving lets the user connect with the server's stored key, "
                "with all rights of its SSH user.",
                style: TextStyle(color: serversMutedText),
              ),
              _heading("Waiting (${waiting.length})"),
              if (waiting.isEmpty)
                const Text("No requests are waiting.",
                    style: TextStyle(color: serversMutedText)),
              for (final request in waiting) _card(request),
              if (decided.isNotEmpty) _heading("Decided"),
              for (final request in decided) _card(request),
            ],
          ),
        ),
      ),
    );
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 10),
        child: Text(text,
            style: const TextStyle(
                color: serversText,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
      );

  Widget _card(AccessRequest request) {
    final isSaving = _saving.contains(request.id);
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(request.requestedAt.toLocal());
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: serversLine),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(request.userName ?? request.userEmail,
                      style: const TextStyle(
                          color: serversText,
                          fontSize: 16,
                          fontWeight: FontWeight.w600)),
                  Text("${request.userEmail} · $date",
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 13)),
                ],
              ),
              _StatusTag(request.status),
            ],
          ),
          const SizedBox(height: 14),
          _detail("Server", request.serverName),
          _detail("Project", request.projectName),
          _detail("Reason", request.reason),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            runSpacing: 10,
            children: [
              if (request.status != ServerAccess.declined)
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFB91C1C)),
                  onPressed:
                      isSaving ? null : () => _decide(request, approve: false),
                  child: Text(request.status == ServerAccess.approved
                      ? "Remove access"
                      : "Disapprove"),
                ),
              if (request.status != ServerAccess.approved)
                FilledButton(
                  onPressed:
                      isSaving ? null : () => _decide(request, approve: true),
                  child: const Text("Approve"),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 76,
              child: Text(label,
                  style: const TextStyle(color: serversMutedText)),
            ),
            Expanded(
              child: SelectableText(value,
                  style: const TextStyle(color: serversText)),
            ),
          ],
        ),
      );
}

class _StatusTag extends StatelessWidget {
  const _StatusTag(this.status);

  final ServerAccess status;

  @override
  Widget build(BuildContext context) {
    final (label, text, background) = switch (status) {
      ServerAccess.approved => (
          "Approved",
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7)
        ),
      ServerAccess.declined => (
          "Disapproved",
          const Color(0xFFB91C1C),
          const Color(0xFFFEE2E2)
        ),
      _ => ("Waiting", const Color(0xFF92400E), const Color(0xFFFEF3C7)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              color: text, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}
