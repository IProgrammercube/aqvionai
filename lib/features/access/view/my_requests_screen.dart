import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/access/view/access_widgets.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// A user's own requests and what was decided. Opening it clears the bell.
class MyRequestsScreen extends ConsumerStatefulWidget {
  const MyRequestsScreen({super.key});

  @override
  ConsumerState<MyRequestsScreen> createState() => _MyRequestsScreenState();
}

class _MyRequestsScreenState extends ConsumerState<MyRequestsScreen> {
  /// Decisions first seen on this visit. They stay marked until it is closed.
  final Set<int> _new = {};

  @override
  void initState() {
    super.initState();
    ref.listenManual(myRequestsProvider, (_, next) {
      final unseen = [
        for (final request in next.value ?? const <AccessRequest>[])
          if (!request.seen) request.id,
      ];
      if (unseen.isEmpty) return;
      _new.addAll(unseen);
      ref.read(myRequestsProvider.notifier).markSeen();
    }, fireImmediately: true);
  }

  @override
  Widget build(BuildContext context) {
    final requests = ref.watch(myRequestsProvider);
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("My requests"),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh",
              onPressed: ref.read(myRequestsProvider.notifier).refresh,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: switch (requests) {
          AsyncError(:final error) => AccessLoadError(error,
              onRetry: () => ref.invalidate(myRequestsProvider)),
          AsyncValue(value: final requests?) => _list(requests),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _list(List<AccessRequest> requests) => SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                if (requests.isEmpty)
                  const Text(
                    "You have no requests. Ask for access to a server in "
                    "Server List.",
                    style: TextStyle(color: serversMutedText),
                  ),
                for (final request in requests) _card(request),
              ],
            ),
          ),
        ),
      );

  Widget _card(AccessRequest request) {
    final isNew = _new.contains(request.id);
    final (message, day) = switch (request.status) {
      ServerAccess.approved => (
          "You can connect to this server now.",
          "Decided"
        ),
      ServerAccess.declined => (
          "You can't connect to this server. You can ask again in Server List.",
          "Decided"
        ),
      _ => ("An admin has not decided yet.", "Sent"),
    };
    final date = MaterialLocalizations.of(context).formatMediumDate(
        (request.decidedAt ?? request.requestedAt).toLocal());
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isNew ? const Color(0xFF4F46E5) : serversLine,
            width: isNew ? 1.5 : 1),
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
              Text(request.serverName,
                  style: const TextStyle(
                      color: serversText,
                      fontSize: 16,
                      fontWeight: FontWeight.w600)),
              Row(
                mainAxisSize: MainAxisSize.min,
                spacing: 10,
                children: [
                  if (isNew)
                    const Text("New",
                        style: TextStyle(
                            color: Color(0xFF4F46E5),
                            fontWeight: FontWeight.w600)),
                  AccessStatusTag(request.status),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(message, style: const TextStyle(color: serversText)),
          const SizedBox(height: 14),
          AccessDetail("Project", request.projectName),
          AccessDetail("Reason", request.reason),
          AccessDetail(day, date),
        ],
      ),
    );
  }
}
