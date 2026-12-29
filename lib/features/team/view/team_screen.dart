import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/team/model/team_member.dart';
import 'package:aqvionai/features/team/view/add_member_dialog.dart';
import 'package:aqvionai/features/team/view_model/team_view_model.dart';

/// The users of an organisation, for its admin and sub-admins.
class TeamScreen extends ConsumerWidget {
  const TeamScreen({super.key, required this.account});

  /// The signed-in admin or sub-admin.
  final Account account;

  Future<void> _add(BuildContext context) async {
    final email = await showDialog<String>(
      context: context,
      builder: (_) => Theme(
        data: serversTheme,
        child: AddMemberDialog(account: account),
      ),
    );
    if (email == null || !context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text("$email can log in now")));
  }

  Future<void> _remove(
      BuildContext context, WidgetRef ref, TeamMember member) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Remove user?"),
        content: Text("${member.username} can't log in any more. "
            "The organisation's servers stay."),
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
    );
    if (confirmed != true || !context.mounted) return;
    try {
      await ref.read(teamViewModelProvider.notifier).remove(member);
    } on ApiException catch (e) {
      if (context.mounted) showErrorMessage(context, e.message);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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
              onPressed: ref.read(teamViewModelProvider.notifier).refresh,
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: switch (team) {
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
                      onPressed: () => ref.invalidate(teamViewModelProvider),
                      child: const Text("Try again"),
                    ),
                  ],
                ),
              ),
            ),
          AsyncValue(value: final members?) => _list(context, ref, members),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _list(BuildContext context, WidgetRef ref, List<TeamMember> members) =>
      SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 860),
            child: ListView(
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
                          account.company ?? "Your organisation",
                          style: const TextStyle(
                              color: serversText,
                              fontSize: 23,
                              fontWeight: FontWeight.bold),
                        ),
                        Text(
                          members.length == 1
                              ? "1 user"
                              : "${members.length} users",
                          style: const TextStyle(color: serversMutedText),
                        ),
                      ],
                    ),
                    FilledButton.icon(
                      onPressed: () => _add(context),
                      icon: const Icon(Icons.person_add_alt_1_rounded,
                          size: 18),
                      label: const Text("Add user"),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                for (final member in members)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _MemberCard(
                      member: member,
                      isSelf: member.username == account.username,
                      onRemove: () => _remove(context, ref, member),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({
    required this.member,
    required this.isSelf,
    required this.onRemove,
  });

  final TeamMember member;
  final bool isSelf;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final name = member.name ?? member.username;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: serversLine),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: const Color(0xFFEEF2FF),
            child: Text(
              name.characters.first.toUpperCase(),
              style: const TextStyle(
                  color: serversPrimary, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isSelf ? "$name (you)" : name,
                      style: const TextStyle(
                          color: serversText,
                          fontSize: 15,
                          fontWeight: FontWeight.w600),
                    ),
                    Text(
                      member.username,
                      style: const TextStyle(
                          color: serversMutedText, fontSize: 13),
                    ),
                  ],
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    member.role.label,
                    style: const TextStyle(
                        color: Color(0xFF4338CA),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
          // Keeps the roles of all users in line.
          SizedBox(
            width: 48,
            height: 48,
            child: member.removable
                ? IconButton(
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: serversMutedText),
                    tooltip: "Remove ${member.username}",
                    onPressed: onRemove,
                  )
                : null,
          ),
        ],
      ),
    );
  }
}
