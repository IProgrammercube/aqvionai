import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/model/access_request.dart';
import 'package:aqvionai/features/access/view/access_decision_buttons.dart';
import 'package:aqvionai/features/access/view/access_widgets.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';
import 'package:aqvionai/features/team/model/team_member.dart';
import 'package:aqvionai/features/team/view/member_widgets.dart';

/// Everything an admin can know about a user: details, servers and requests.
class MemberScreen extends ConsumerWidget {
  const MemberScreen({super.key, required this.member, required this.account});

  final TeamMember member;

  /// The signed-in admin or sub-admin.
  final Account account;

  String get _name => member.name ?? member.username;

  Future<void> _remove(BuildContext context, WidgetRef ref) async {
    if (await removeMember(context, ref, member) && context.mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serverListViewModelProvider);
    final requests = ref.watch(accessRequestsProvider);
    void reload() {
      ref.invalidate(serverListViewModelProvider);
      ref.invalidate(accessRequestsProvider);
    }

    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text("User details")),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _profile(context, ref),
                  ...switch ((servers, requests)) {
                    (AsyncError(:final error), _) ||
                    (_, AsyncError(:final error)) =>
                      [AccessLoadError(error, onRetry: reload)],
                    (
                      AsyncValue(value: final servers?),
                      AsyncValue(value: final requests?)
                    ) =>
                      _access(context, servers, [
                        for (final request in requests)
                          if (request.userEmail == member.username) request,
                      ]),
                    _ => const [
                        Padding(
                          padding: EdgeInsets.all(40),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      ],
                  },
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _profile(BuildContext context, WidgetRef ref) => TeamPanel(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 14,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MemberAvatar(member, radius: 28),
                    const SizedBox(width: 16),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 6,
                        children: [
                          Text(
                            member.username == account.username
                                ? "$_name (you)"
                                : _name,
                            style: const TextStyle(
                                color: serversText,
                                fontSize: 21,
                                fontWeight: FontWeight.bold),
                          ),
                          RoleTag(member.role),
                        ],
                      ),
                    ),
                  ],
                ),
                if (member.removable)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB91C1C)),
                    onPressed: () => _remove(context, ref),
                    icon: const Icon(Icons.person_remove_outlined, size: 18),
                    label: const Text("Remove user"),
                  ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 18),
              child: Divider(height: 1, color: serversLine),
            ),
            Wrap(
              spacing: 40,
              runSpacing: 16,
              children: [
                _fact("Email", member.username),
                _fact("Organisation", account.company ?? "Your organisation"),
                _fact("Added", _date(context, member.createdAt)),
                _fact(
                  "What this role can do",
                  switch (member.role) {
                    Role.admin => "Everything: users, servers and requests",
                    Role.subAdmin =>
                      "Manage servers, requests and users, except sub-admins",
                    _ => "Connect to servers after approval",
                  },
                ),
              ],
            ),
          ],
        ),
      );

  Widget _fact(String label, String value) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: serversMutedText, fontSize: 13)),
          const SizedBox(height: 3),
          SelectableText(value,
              style: const TextStyle(
                  color: serversText, fontWeight: FontWeight.w600)),
        ],
      );

  List<Widget> _access(BuildContext context, List<SavedServer> servers,
      List<AccessRequest> requests) {
    if (managesServers(member.role)) {
      return [
        _heading("Servers (${servers.length})"),
        const Text("This role can connect to every server without approval.",
            style: TextStyle(color: serversMutedText)),
        const SizedBox(height: 10),
        if (servers.isEmpty)
          _empty("The organisation has no servers yet.")
        else
          _panel([for (final server in servers) _serverRow(server)]),
      ];
    }
    List<AccessRequest> having(ServerAccess status) => [
          for (final request in requests)
            if (request.status == status) request,
        ];
    final approved = having(ServerAccess.approved);
    final waiting = having(ServerAccess.pending);
    final declined = having(ServerAccess.declined);
    final asked = {for (final request in requests) request.serverId};
    final others = [
      for (final server in servers)
        if (!asked.contains(server.id)) server,
    ];
    Widget list(List<AccessRequest> requests) => _panel([
          for (final request in requests)
            _requestRow(context, request, servers),
        ]);
    return [
      if (waiting.isNotEmpty) ...[
        _heading("Waiting for a decision (${waiting.length})"),
        list(waiting),
      ],
      _heading("Can connect to (${approved.length})"),
      if (approved.isEmpty)
        _empty("This user can't connect to any server yet.")
      else
        list(approved),
      if (declined.isNotEmpty) ...[
        _heading("Disapproved (${declined.length})"),
        list(declined),
      ],
      if (others.isNotEmpty) ...[
        _heading("Not requested (${others.length})"),
        _panel([for (final server in others) _serverRow(server)]),
      ],
    ];
  }

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 26, bottom: 10),
        child: Text(text,
            style: const TextStyle(
                color: serversText,
                fontSize: 17,
                fontWeight: FontWeight.bold)),
      );

  Widget _empty(String text) => TeamPanel(
        padding: const EdgeInsets.all(20),
        child: Text(text, style: const TextStyle(color: serversMutedText)),
      );

  Widget _panel(List<Widget> rows) => TeamPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (index, row) in rows.indexed) ...[
              if (index > 0) const Divider(height: 1, color: serversLine),
              row,
            ],
          ],
        ),
      );

  Widget _serverName(String name, SavedServer? server) => Row(
        children: [
          const Icon(Icons.dns_outlined, color: serversPrimary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: const TextStyle(
                        color: serversText,
                        fontSize: 15,
                        fontWeight: FontWeight.w600)),
                if (server != null)
                  Text("${server.username}@${server.host}:${server.port}",
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 13)),
              ],
            ),
          ),
        ],
      );

  Widget _serverRow(SavedServer server) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: _serverName(server.name, server),
      );

  Widget _requestRow(BuildContext context, AccessRequest request,
      List<SavedServer> servers) {
    final server =
        servers.where((server) => server.id == request.serverId).firstOrNull;
    return Padding(
      key: ValueKey(request.id),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: _serverName(request.serverName, server)),
              const SizedBox(width: 10),
              AccessStatusTag(request.status),
            ],
          ),
          const SizedBox(height: 14),
          AccessDetail("Project", request.projectName),
          AccessDetail("Reason", request.reason),
          AccessDetail("Asked", _date(context, request.requestedAt)),
          if (request.decidedAt case final decidedAt?)
            AccessDetail("Decided", _date(context, decidedAt)),
          AccessDecisionButtons(request),
        ],
      ),
    );
  }

  static String _date(BuildContext context, DateTime time) =>
      MaterialLocalizations.of(context).formatShortDate(time.toLocal());
}
