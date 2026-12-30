import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/billing/view/payment_panel.dart';
import 'package:aqvionai/features/billing/view/plan_notice.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';
import 'package:aqvionai/features/team/view/member_widgets.dart';

const _green = Color(0xFF15803D);
const _red = Color(0xFFB91C1C);

/// Coloured top of the profile with the user's initials, name and tags.
class ProfileBanner extends StatelessWidget {
  const ProfileBanner(this.account, {super.key});

  final Account account;

  static String _initials(String name) => name
      .trim()
      .split(RegExp(r'\s+'))
      .where((word) => word.isNotEmpty)
      .take(2)
      .map((word) => word.characters.first.toUpperCase())
      .join();

  @override
  Widget build(BuildContext context) {
    final name = account.name ?? account.username;
    return TeamPanel(
      child: Stack(
        children: [
          Container(
            height: 104,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF312E81), serversPrimary, Color(0xFF0EA5E9)],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 56, 24, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 43,
                    backgroundColor: const Color(0xFFEEF2FF),
                    child: Text(
                      _initials(name),
                      style: const TextStyle(
                        color: serversPrimary,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  name,
                  style: const TextStyle(
                    color: serversText,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    if (account.role case final role?) RoleTag(role),
                    _Tag(
                      switch (account.plan) {
                        Plan.enterprise => "Company account",
                        Plan.trial when account.paid => "Single user",
                        Plan.trial => "Free trial",
                        null => "Full access",
                      },
                      serversMutedText,
                      const Color(0xFFF1F5F9),
                    ),
                    account.active
                        ? const _Tag("Active", _green, Color(0xFFDCFCE7))
                        : const _Tag("Plan ended", _red, Color(0xFFFEE2E2)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, this.color, this.background);

  final String text;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(
        color: color,
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

/// Plan, time left and servers in use, side by side where there is room.
class ProfileFigures extends ConsumerWidget {
  const ProfileFigures(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final servers = ref.watch(serverListViewModelProvider);
    final used = servers.value?.length;
    final limit = account.maxServers;
    final end = account.expiresAt;
    final days = end == null ? null : daysLeft(end).clamp(0, 100000);
    final tiles = [
      _Figure(
        icon: Icons.workspace_premium_rounded,
        color: serversPrimary,
        label: "Plan",
        value: account.plan == null
            ? "No limits"
            : account.paid
            ? account.tier!.label
            : account.plan == Plan.trial
            ? "Trial"
            : "Not paid yet",
        note: account.paid ? "Paid for 30 days at a time" : "No payment yet",
        showNote: account.plan != null,
      ),
      _Figure(
        icon: Icons.event_available_rounded,
        color: days != null && days <= 7 ? _red : _green,
        label: "Time left",
        value: days == null
            ? "No end date"
            : days == 1
            ? "1 day"
            : "$days days",
        note: end == null ? "" : "Ends on ${formatDay(end)}",
        showNote: end != null,
      ),
      _Figure(
        icon: Icons.dns_rounded,
        color: const Color(0xFF0369A1),
        label: "Servers in use",
        value: used == null
            ? (servers.hasError ? "Not available" : "…")
            : limit == null
            ? "$used"
            : "$used of $limit",
        note: limit == null ? "No limit" : "",
        showNote: limit == null,
        share: used == null || limit == null || limit == 0
            ? null
            : (used / limit).clamp(0.0, 1.0),
      ),
    ];
    return LayoutBuilder(
      builder: (context, box) => box.maxWidth < 640
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: tiles,
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 18,
                children: [for (final tile in tiles) Expanded(child: tile)],
              ),
            ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
    required this.note,
    required this.showNote,
    this.share,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;
  final String note;
  final bool showNote;

  /// From 0 to 1, drawn as a bar.
  final double? share;

  @override
  Widget build(BuildContext context) => TeamPanel(
    padding: const EdgeInsets.all(18),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 14,
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(color: serversMutedText, fontSize: 13),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  color: serversText,
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
              if (showNote)
                Text(
                  note,
                  style: const TextStyle(
                    color: serversMutedText,
                    fontSize: 12.5,
                  ),
                ),
              if (share case final share?)
                Padding(
                  padding: const EdgeInsets.only(top: 9),
                  child: LinearProgressIndicator(
                    value: share,
                    color: share >= 1 ? _red : color,
                    backgroundColor: serversLine,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );
}

class ProfileDetails extends StatelessWidget {
  const ProfileDetails(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context) => BillingPanel(
    title: "Account details",
    children: [
      for (final (icon, label, value) in [
        (
          Icons.alternate_email_rounded,
          account.name == null ? "Username" : "Email",
          account.username,
        ),
        if (account.company case final company?)
          (Icons.apartment_rounded, "Organisation", company),
        (
          Icons.dns_outlined,
          "Server limit",
          account.maxServers == null
              ? "Unlimited"
              : "Up to ${account.maxServers}",
        ),
      ])
        Row(
          spacing: 14,
          children: [
            Icon(icon, color: serversMutedText, size: 21),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: serversMutedText,
                      fontSize: 12.5,
                    ),
                  ),
                  SelectableText(
                    value,
                    style: const TextStyle(
                      color: serversText,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
    ],
  );
}

/// What the user's role allows. The backend decides; this only tells.
class ProfileAccess extends StatelessWidget {
  const ProfileAccess(this.account, {super.key});

  final Account account;

  @override
  Widget build(BuildContext context) => BillingPanel(
    title: "What you can do",
    children: [
      for (final (allowed, text, note) in [
        (
          account.active,
          "Connect to servers",
          !account.active
              ? "Paused until the plan is paid"
              : account.canManageServers
              ? "All servers"
              : "Those that were approved for you",
        ),
        (
          account.canManageServers,
          "Add and remove servers",
          account.canManageServers ? null : "Admin and sub-admins only",
        ),
        if (account.role != null)
          (
            account.canManageUsers,
            "Manage users and requests",
            account.canManageUsers ? null : "Admin and sub-admins only",
          ),
        if (account.plan != null)
          (
            account.canPay,
            "Pay and renew the plan",
            account.canPay ? null : "Admin only",
          ),
      ])
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Icon(
              allowed ? Icons.check_circle_rounded : Icons.lock_outline_rounded,
              color: allowed ? _green : serversMutedText,
              size: 20,
              semanticLabel: allowed ? "Allowed" : "Not allowed",
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    text,
                    style: TextStyle(
                      color: allowed ? serversText : serversMutedText,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (note != null)
                    Text(
                      note,
                      style: const TextStyle(
                        color: serversMutedText,
                        fontSize: 12.5,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
    ],
  );
}
