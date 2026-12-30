import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/access/view/access_decision_buttons.dart';
import 'package:aqvionai/features/access/view/access_widgets.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Where an admin or sub-admin approves or declines access to servers.
class AccessRequestsScreen extends ConsumerWidget {
  const AccessRequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
          AsyncError(:final error) => AccessLoadError(error,
              onRetry: () => ref.invalidate(accessRequestsProvider)),
          AsyncValue(value: final requests?) => _list(context, requests),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _list(BuildContext context, List<AccessRequest> requests) {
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
              for (final request in waiting) _card(context, request),
              if (decided.isNotEmpty) _heading("Decided"),
              for (final request in decided) _card(context, request),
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

  Widget _card(BuildContext context, AccessRequest request) {
    final date = MaterialLocalizations.of(context)
        .formatMediumDate(request.requestedAt.toLocal());
    return Container(
      key: ValueKey(request.id),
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
              AccessStatusTag(request.status),
            ],
          ),
          const SizedBox(height: 14),
          AccessDetail("Server", request.serverName),
          AccessDetail("Project", request.projectName),
          AccessDetail("Reason", request.reason),
          const SizedBox(height: 8),
          AccessDecisionButtons(request),
        ],
      ),
    );
  }
}
