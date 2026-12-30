import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/view/access_widgets.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';
import 'package:aqvionai/features/team/model/team_member.dart';
import 'package:aqvionai/features/team/view/add_member_dialog.dart';
import 'package:aqvionai/features/team/view/member_screen.dart';
import 'package:aqvionai/features/team/view/member_widgets.dart';
import 'package:aqvionai/features/team/view_model/team_view_model.dart';

/// The users of an organisation, for its admin and sub-admins.
class TeamScreen extends ConsumerStatefulWidget {
  const TeamScreen({super.key, required this.account});

  /// The signed-in admin or sub-admin.
  final Account account;

  @override
  ConsumerState<TeamScreen> createState() => _TeamScreenState();
}

class _TeamScreenState extends ConsumerState<TeamScreen> {
  String _search = "";

  Account get _account => widget.account;

  Future<void> _add() async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => Theme(
        data: serversTheme,
        child: AddMemberDialog(account: _account),
      ),
    );
    if (email == null || !mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("$email can log in now")));
  }

  void _open(TeamMember member) => Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => MemberScreen(member: member, account: _account)),
      );

  void _refresh() {
    ref.read(teamViewModelProvider.notifier).refresh();
    ref.read(accessRequestsProvider.notifier).refresh();
    ref.read(serverListViewModelProvider.notifier).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(teamViewModelProvider);
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(
          title: const Text("Users & Roles"),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded),
              tooltip: "Refresh",
              onPressed: _refresh,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: switch (team) {
          AsyncError(:final error) => AccessLoadError(error,
              onRetry: () => ref.invalidate(teamViewModelProvider)),
          AsyncValue(value: final members?) => SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 1080),
                  child: LayoutBuilder(
                    builder: (context, constraints) =>
                        _content(members, constraints.maxWidth >= 760),
                  ),
                ),
              ),
            ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _content(List<TeamMember> members, bool isWide) {
    final servers = ref.watch(serverListViewModelProvider).value;
    final requests = ref.watch(accessRequestsProvider).value;
    final search = _search.trim().toLowerCase();
    final shown = [
      for (final member in members)
        if ("${member.name ?? ""} ${member.username} ${member.role.label}"
            .toLowerCase()
            .contains(search))
          member,
    ];

    /// Which servers the user can connect to, and how many requests wait.
    (String, int) access(TeamMember member) {
      if (managesServers(member.role)) return ("All servers", 0);
      if (requests == null) return ("–", 0);
      final own = [
        for (final request in requests)
          if (request.userEmail == member.username) request,
      ];
      final approved = [
        for (final request in own)
          if (request.status == ServerAccess.approved) request.serverName,
      ];
      return (
        switch (approved.length) {
          0 => "No servers",
          1 || 2 => approved.join(", "),
          final count => "$count servers",
        },
        own.where((r) => r.status == ServerAccess.pending).length
      );
    }

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16,
          runSpacing: 14,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _account.company ?? "Your organisation",
                  style: const TextStyle(
                      color: serversText,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
                Text(
                  members.length == 1 ? "1 user" : "${members.length} users",
                  style: const TextStyle(color: serversMutedText),
                ),
              ],
            ),
            FilledButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.person_add_alt_1_rounded, size: 18),
              label: const Text("Add user"),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _figures([
          (
            Icons.shield_outlined,
            "Admins",
            members.where((m) => managesServers(m.role)).length
          ),
          (
            Icons.group_outlined,
            "Other users",
            members.where((m) => !managesServers(m.role)).length
          ),
          (Icons.dns_outlined, "Servers", servers?.length),
          (
            Icons.hourglass_top_rounded,
            "Waiting requests",
            requests?.where((r) => r.status == ServerAccess.pending).length
          ),
        ], isWide),
        const SizedBox(height: 16),
        TextField(
          onChanged: (value) => setState(() => _search = value),
          decoration: const InputDecoration(
            hintText: "Search by name, email or role",
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 16),
        TeamPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isWide) const _TableHead(),
              if (shown.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text("No user matches your search.",
                      style: TextStyle(color: serversMutedText)),
                ),
              for (final (index, member) in shown.indexed) ...[
                if (index > 0 || isWide)
                  const Divider(height: 1, color: serversLine),
                _MemberRow(
                  member: member,
                  isSelf: member.username == _account.username,
                  isWide: isWide,
                  access: access(member),
                  onOpen: () => _open(member),
                  onRemove: () => removeMember(context, ref, member),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  /// Four figures side by side, or two by two on a phone.
  Widget _figures(List<(IconData, String, int?)> figures, bool isWide) {
    Widget row(List<(IconData, String, int?)> figures) => Row(
          spacing: 12,
          children: [
            for (final (icon, label, value) in figures)
              Expanded(
                child: TeamPanel(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: serversPrimary, size: 21),
                      const SizedBox(height: 10),
                      Text("${value ?? "–"}",
                          style: const TextStyle(
                              color: serversText,
                              fontSize: 22,
                              fontWeight: FontWeight.bold)),
                      Text(label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: serversMutedText, fontSize: 13)),
                    ],
                  ),
                ),
              ),
          ],
        );
    return isWide
        ? row(figures)
        : Column(
            spacing: 12,
            children: [row(figures.sublist(0, 2)), row(figures.sublist(2))],
          );
  }
}

const _userFlex = 5;
const _roleFlex = 3;
const _serversFlex = 4;
const _addedFlex = 2;

/// Room for the delete button and the arrow.
const _actionsWidth = 84.0;

class _TableHead extends StatelessWidget {
  const _TableHead();

  @override
  Widget build(BuildContext context) {
    Widget cell(String text, int flex) => Expanded(
          flex: flex,
          child: Text(text,
              style: const TextStyle(
                  color: serversMutedText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        );
    return Container(
      color: const Color(0xFFF9FAFB),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: Row(
        children: [
          cell("User", _userFlex),
          cell("Role", _roleFlex),
          cell("Can connect to", _serversFlex),
          cell("Added", _addedFlex),
          const SizedBox(width: _actionsWidth),
        ],
      ),
    );
  }
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.member,
    required this.isSelf,
    required this.isWide,
    required this.access,
    required this.onOpen,
    required this.onRemove,
  });

  final TeamMember member;
  final bool isSelf;
  final bool isWide;
  final (String, int) access;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final name = member.name ?? member.username;
    final (servers, waiting) = access;
    final user = Row(
      children: [
        MemberAvatar(member),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isSelf ? "$name (you)" : name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: serversText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600),
              ),
              Text(
                member.username,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: serversMutedText, fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
      ],
    );
    final role = RoleTag(member.role);
    final serverAccess = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(servers,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: serversText)),
        if (waiting > 0)
          Text(waiting == 1 ? "1 request waiting" : "$waiting requests waiting",
              style: const TextStyle(
                  color: Color(0xFF92400E),
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
      ],
    );
    final actions = SizedBox(
      width: _actionsWidth,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          if (member.removable)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: serversMutedText),
              tooltip: "Remove ${member.username}",
              onPressed: onRemove,
            ),
          const Icon(Icons.chevron_right_rounded, color: serversMutedText),
        ],
      ),
    );

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onOpen,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          child: isWide
              ? Row(
                  children: [
                    Expanded(flex: _userFlex, child: user),
                    Expanded(
                      flex: _roleFlex,
                      child:
                          Align(alignment: Alignment.centerLeft, child: role),
                    ),
                    Expanded(flex: _serversFlex, child: serverAccess),
                    Expanded(
                      flex: _addedFlex,
                      child: Text(
                        MaterialLocalizations.of(context)
                            .formatShortDate(member.createdAt.toLocal()),
                        style: const TextStyle(color: serversMutedText),
                      ),
                    ),
                    actions,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [Expanded(child: user), actions]),
                    const SizedBox(height: 10),
                    role,
                    const SizedBox(height: 8),
                    serverAccess,
                  ],
                ),
        ),
      ),
    );
  }
}
