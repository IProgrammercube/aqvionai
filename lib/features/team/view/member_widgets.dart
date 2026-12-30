import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/team/model/team_member.dart';
import 'package:aqvionai/features/team/view_model/team_view_model.dart';

/// Whether this role connects to every server and decides about requests.
bool managesServers(Role role) => role == Role.admin || role == Role.subAdmin;

/// A white area with a thin line around it.
class TeamPanel extends StatelessWidget {
  const TeamPanel({super.key, required this.child, this.padding});

  final Widget child;
  final EdgeInsets? padding;

  @override
  Widget build(BuildContext context) => Container(
        clipBehavior: Clip.antiAlias,
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: serversLine),
          boxShadow: const [
            BoxShadow(
                color: Color(0x0A111827), blurRadius: 12, offset: Offset(0, 3)),
          ],
        ),
        child: child,
      );
}

class RoleTag extends StatelessWidget {
  const RoleTag(this.role, {super.key});

  final Role role;

  @override
  Widget build(BuildContext context) {
    final (text, background) = switch (role) {
      Role.admin => (const Color(0xFF4338CA), const Color(0xFFEEF2FF)),
      Role.subAdmin => (const Color(0xFF1D4ED8), const Color(0xFFDBEAFE)),
      Role.platformEngineer => (
          const Color(0xFF0F766E),
          const Color(0xFFCCFBF1)
        ),
      Role.readWriteUser => (const Color(0xFF475569), const Color(0xFFF1F5F9)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(role.label,
          style: TextStyle(
              color: text, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

class MemberAvatar extends StatelessWidget {
  const MemberAvatar(this.member, {super.key, this.radius = 19});

  final TeamMember member;
  final double radius;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: radius,
        backgroundColor: const Color(0xFFEEF2FF),
        child: Text(
          (member.name ?? member.username).characters.first.toUpperCase(),
          style: TextStyle(
              color: serversPrimary,
              fontSize: radius * 0.85,
              fontWeight: FontWeight.bold),
        ),
      );
}

/// Asks first. Returns true once the user was removed.
Future<bool> removeMember(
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
  if (confirmed != true || !context.mounted) return false;
  try {
    await ref.read(teamViewModelProvider.notifier).remove(member);
    return true;
  } on ApiException catch (e) {
    if (context.mounted) showErrorMessage(context, e.message);
    return false;
  }
}
