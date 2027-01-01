import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/auth/view_model/session_view_model.dart';
import 'package:aqvionai/features/billing/view/billing_screen.dart';
import 'package:aqvionai/features/connections/view/connections_screen.dart';
import 'package:aqvionai/features/profile/view/profile_screen.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/team/view/team_screen.dart';
import 'package:aqvionai/features/workspace/view/open_window.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

const _primary = Color(0xFF4F46E5);
const _titleColor = Color(0xFF4338CA);
const _darkText = Color(0xFF111827);
const _bodyText = Color(0xFF4B5563);
const _line = Color(0xFFE5E7EB);

/// Menu on the left of the wide dashboard.
class DashboardSidebar extends StatelessWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      decoration: const BoxDecoration(
        border: Border(right: BorderSide(color: _line)),
      ),
      child: const DashboardMenu(),
    );
  }
}

/// The app's main menu, used by the sidebar and by the mobile drawer.
class DashboardMenu extends ConsumerStatefulWidget {
  const DashboardMenu({super.key, this.inDrawer = false});

  /// Closes the drawer before opening a screen.
  final bool inDrawer;

  @override
  ConsumerState<DashboardMenu> createState() => _DashboardMenuState();
}

class _DashboardMenuState extends ConsumerState<DashboardMenu> {
  bool _serversOpen = false;
  bool _dockerOpen = false;

  void _open(Widget screen) {
    final navigator = Navigator.of(context);
    if (widget.inDrawer) navigator.pop();
    navigator.push(MaterialPageRoute(builder: (_) => screen));
  }

  void _work(WorkKind kind) {
    final navigator = Navigator.of(context);
    if (widget.inDrawer) navigator.pop();
    openWindow(navigator, kind);
  }

  /// Asks first if this would close server screens.
  Future<void> _logout() async {
    if (ref.read(workspaceProvider).windows.isNotEmpty) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text("Log out?"),
          content: const Text("This closes your open terminals and other "
              "server screens, and ends anything running in them."),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("Cancel"),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text("Log out"),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    await ref.read(sessionProvider.notifier).logout();
  }

  void _openTeam() {
    final account = ref.read(accountProvider).value;
    account != null && account.canManageUsers
        ? _open(TeamScreen(account: account))
        : _notify("Users & Roles is for admins and sub-admins of a company");
  }

  void _openBilling() {
    final account = ref.read(accountProvider).value;
    account != null && account.canPay
        ? _open(const BillingScreen())
        : _notify(account?.plan == null
            ? "This account has no limits, so there is nothing to pay"
            : "Only the admin of your organisation can see and pay the plan");
  }

  void _comingSoon(String feature) =>
      _notify("$feature is not available yet");

  void _notify(String message) {
    final messenger = ScaffoldMessenger.of(context);
    if (widget.inDrawer) Navigator.pop(context);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Widget _soonItem(
          IconData icon, Color color, String title, String description) =>
      _MenuItem(
        icon: icon,
        color: color,
        title: title,
        description: description,
        soon: true,
        onTap: () => _comingSoon(title),
      );

  @override
  Widget build(BuildContext context) {
    final canManageServers =
        ref.watch(accountProvider).value?.canManageServers ?? true;
    return Material(
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            const _Header(),
            const Divider(height: 1, color: _line),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 16),
                children: [
                  _MenuItem(
                    icon: Icons.dashboard_rounded,
                    color: _primary,
                    title: "Dashboard",
                    description: "Overview of your platform.",
                    selected: true,
                    onTap: widget.inDrawer ? () => Navigator.pop(context) : null,
                  ),
                  const _SectionTitle(),
                  _MenuItem(
                    icon: Icons.dns_rounded,
                    color: const Color(0xFF2563EB),
                    title: "Server Management",
                    description: canManageServers
                        ? "Add, view and remove your servers."
                        : "View your organisation's servers.",
                    expanded: _serversOpen,
                    onTap: () => setState(() => _serversOpen = !_serversOpen),
                  ),
                  if (_serversOpen)
                    _SubItems(
                      children: [
                        if (canManageServers)
                          _SubItem(
                            icon: Icons.add_circle_outline,
                            title: "Add Server",
                            onTap: () => _open(const AddServerScreen()),
                          ),
                        _SubItem(
                          icon: Icons.format_list_bulleted,
                          title: "Server List",
                          onTap: () => _open(const ServerListScreen()),
                        ),
                        _SubItem(
                          icon: Icons.language,
                          title: "Web Server",
                          soon: true,
                          onTap: () => _comingSoon("Web Server"),
                        ),
                      ],
                    ),
                  _MenuItem(
                    icon: Icons.terminal_rounded,
                    color: const Color(0xFF334155),
                    title: "SSH Terminal",
                    description: "Run commands over SSH, with history.",
                    onTap: () => _work(WorkKind.terminal),
                  ),
                  _MenuItem(
                    icon: Icons.directions_boat_filled,
                    color: const Color(0xFF0284C7),
                    title: "Docker",
                    description: "See, run and update containers.",
                    expanded: _dockerOpen,
                    onTap: () => setState(() => _dockerOpen = !_dockerOpen),
                  ),
                  if (_dockerOpen)
                    _SubItems(
                      children: [
                        _SubItem(
                          icon: Icons.rocket_launch_outlined,
                          title: "Simple Deploy",
                          onTap: () => _work(WorkKind.docker),
                        ),
                        _SubItem(
                          icon: Icons.build_outlined,
                          title: "Build from Git",
                          onTap: () => _work(WorkKind.build),
                        ),
                        _SubItem(
                          icon: Icons.account_tree_outlined,
                          title: "Multiple Services",
                          onTap: () => _work(WorkKind.stack),
                        ),
                        _SubItem(
                          icon: Icons.layers_outlined,
                          title: "Images",
                          soon: true,
                          onTap: () => _comingSoon("Images"),
                        ),
                      ],
                    ),
                  _soonItem(
                      Icons.hub_rounded,
                      const Color(0xFF4F46E5),
                      "Kubernetes",
                      "Manage pods, deployments, services, namespaces and logs."),
                  _MenuItem(
                    icon: Icons.bar_chart_rounded,
                    color: const Color(0xFF16A34A),
                    title: "Server Activity",
                    description:
                        "Live CPU, memory, disk, network and processes.",
                    onTap: () => _work(WorkKind.activity),
                  ),
                  _MenuItem(
                    icon: Icons.folder_rounded,
                    color: const Color(0xFFD97706),
                    title: "File Manager",
                    description:
                        "Browse, edit, upload and download files, and manage cron jobs.",
                    onTap: () => _work(WorkKind.files),
                  ),
                  _MenuItem(
                    icon: Icons.miscellaneous_services_rounded,
                    color: const Color(0xFFDC2626),
                    title: "Services & Logs",
                    description:
                        "Start, stop and restart services, and follow their logs.",
                    onTap: () => _work(WorkKind.services),
                  ),
                  _MenuItem(
                    icon: Icons.inventory_2_rounded,
                    color: const Color(0xFF7C3AED),
                    title: "Package Installer",
                    description:
                        "Install and uninstall Docker, Podman, Java and more.",
                    onTap: () => _work(WorkKind.installer),
                  ),
                  _MenuItem(
                    icon: Icons.construction_rounded,
                    color: const Color(0xFFB45309),
                    title: "Jenkins & Connections",
                    description:
                        "Save logins for Git, JFrog and registries, for Jenkins.",
                    onTap: canManageServers
                        ? () => _open(const ConnectionsScreen())
                        : () => _notify("Jenkins & Connections is for admins "
                            "and sub-admins"),
                  ),
                  _soonItem(
                      Icons.rocket_launch_rounded,
                      const Color(0xFFDB2777),
                      "Deployments",
                      "Git pull, build, deploy, restart, rollback & history."),
                  _MenuItem(
                    icon: Icons.group_rounded,
                    color: const Color(0xFF0891B2),
                    title: "Users & Roles",
                    description:
                        "Add users to your organisation and give them a role.",
                    onTap: _openTeam,
                  ),
                  _MenuItem(
                    icon: Icons.account_circle_rounded,
                    color: const Color(0xFF4F46E5),
                    title: "My Profile",
                    description:
                        "Your details, subscription and payment history.",
                    onTap: () => _open(const ProfileScreen()),
                  ),
                  _MenuItem(
                    icon: Icons.credit_card_rounded,
                    color: const Color(0xFF059669),
                    title: "Plan & Billing",
                    description: "See, pay and renew your plan.",
                    onTap: _openBilling,
                  ),
                  _soonItem(
                      Icons.key_rounded,
                      const Color(0xFFCA8A04),
                      "SSH Keys",
                      "Add & manage SSH keys for passwordless authentication."),
                  _soonItem(
                      Icons.settings_rounded,
                      const Color(0xFF64748B),
                      "Settings",
                      "App settings, theme, notifications, backup & more."),
                ],
              ),
            ),
            const Divider(height: 1, color: _line),
            Padding(
              padding: const EdgeInsets.all(12),
              child: FilledButton.icon(
                onPressed: _logout,
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text("Log out"),
                style: FilledButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size.fromHeight(44),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 20, 16, 16),
      child: Row(
        children: [
          Image.asset("assets/Cube.png", height: 44, width: 44),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Aqvion AI",
                  style: TextStyle(
                    color: _darkText,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  "All-in-One DevOps & Server Management Platform",
                  style:
                      TextStyle(color: _bodyText, fontSize: 12, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.fromLTRB(10, 16, 10, 8),
      child: Row(
        children: [
          Icon(Icons.local_fire_department_rounded,
              size: 18, color: Color(0xFFF97316)),
          SizedBox(width: 6),
          Expanded(
            child: Text(
              "KEY FEATURES",
              style: TextStyle(
                color: _darkText,
                fontSize: 13,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.color,
    required this.title,
    required this.description,
    this.selected = false,
    this.soon = false,
    this.expanded,
    this.onTap,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String description;
  final bool selected;
  final bool soon;

  /// Set for an item with sub-items: whether they are shown.
  final bool? expanded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: selected,
      expanded: expanded,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Material(
          color: selected ? const Color(0xFFEEF2FF) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            hoverColor: const Color(0xFFF3F4F6),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 21, color: color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  color: _titleColor,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            if (soon) const _SoonTag(),
                            if (expanded != null)
                              Icon(
                                expanded!
                                    ? Icons.expand_less
                                    : Icons.expand_more,
                                size: 20,
                                color: _bodyText,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: const TextStyle(
                              color: _bodyText, fontSize: 12, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The items of an open menu item.
class _SubItems extends StatefulWidget {
  const _SubItems({required this.children});

  final List<Widget> children;

  @override
  State<_SubItems> createState() => _SubItemsState();
}

class _SubItemsState extends State<_SubItems> {
  @override
  void initState() {
    super.initState();
    // In a short window they would open below the edge, unseen.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Scrollable.ensureVisible(
        context,
        duration: const Duration(milliseconds: 200),
        alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
      );
    });
  }

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 28, bottom: 6),
        padding: const EdgeInsets.only(left: 12),
        decoration: const BoxDecoration(
          border: Border(left: BorderSide(color: _line, width: 2)),
        ),
        child: Column(children: widget.children),
      );
}

class _SubItem extends StatelessWidget {
  const _SubItem({
    required this.icon,
    required this.title,
    required this.onTap,
    this.soon = false,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final bool soon;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      hoverColor: const Color(0xFFF3F4F6),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
        child: Row(
          children: [
            Icon(icon, size: 18, color: _primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: _darkText,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (soon) const _SoonTag(),
          ],
        ),
      ),
    );
  }
}

/// Marks a feature that is not built yet.
class _SoonTag extends StatelessWidget {
  const _SoonTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFFF3F4F6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        "Soon",
        style: TextStyle(
          color: _bodyText,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
