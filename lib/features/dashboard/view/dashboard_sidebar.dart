import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/session_view_model.dart';
import 'package:aqvionai/features/servers/view/add_server_screen.dart';
import 'package:aqvionai/features/servers/view/server_list_screen.dart';
import 'package:aqvionai/features/terminal/view/terminal_screen.dart';

class DashboardSidebar extends ConsumerWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      width: 260,
      color: const Color(0xFF1F2937),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 30),

            // Logo + Brand Name
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset("assets/Cube.png", height: 42, width: 42),
                const SizedBox(width: 10),
                const Text(
                  "Aqvion AI",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: [

                  MenuItem(
                    icon: Icons.dashboard,
                    title: "Dashboard",
                    selected: true,
                    onTap: () {},
                  ),

                  // 🔽 Styled Servers Dropdown
                  Container(
                    margin: const EdgeInsets.symmetric(vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        dividerColor: Colors.transparent,
                        iconTheme: const IconThemeData(color: Colors.white),
                        unselectedWidgetColor: Colors.white,
                      ),
                      child: ExpansionTile(
                        leading: const Icon(Icons.dns, color: Colors.white),
                        title: const Text(
                          "Servers",
                          style: TextStyle(color: Colors.white, fontSize: 18),
                        ),
                        childrenPadding: const EdgeInsets.only(left: 20),
                        collapsedIconColor: Colors.white,
                        iconColor: Colors.white,
                        children: [
                          _serverSubItem(
                            icon: Icons.add_box,
                            title: "Add Server",
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const AddServerScreen()),
                              );
                            },
                          ),
                          _serverSubItem(
                            icon: Icons.cloud,
                            title: "Server List",
                            onTap: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => const ServerListScreen()),
                              );
                            },
                          ),
                          _serverSubItem(
                            icon: Icons.cloud,
                            title: "Web Server",
                            onTap: () {},
                          ),
                        ],
                      ),
                    ),
                  ),

                  MenuItem(
                    icon: Icons.terminal,
                    title: "Terminal",
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const TerminalScreen()),
                      );
                    },
                  ),

                  MenuItem(icon: Icons.dock, title: "Docker", onTap: () {}),
                  MenuItem(icon: Icons.cloud, title: "Kubernetes", onTap: () {}),
                  MenuItem(icon: Icons.monitor_heart, title: "Monitoring", onTap: () {}),
                  MenuItem(icon: Icons.folder, title: "File Manager", onTap: () {}),
                  MenuItem(icon: Icons.article, title: "Logs", onTap: () {}),
                  MenuItem(icon: Icons.settings, title: "Services", onTap: () {}),
                  MenuItem(icon: Icons.rocket_launch, title: "Deployments", onTap: () {}),
                  MenuItem(icon: Icons.people, title: "Users & Roles", onTap: () {}),
                  MenuItem(icon: Icons.key, title: "SSH Keys", onTap: () {}),

                  const Divider(color: Colors.white24),

                  MenuItem(icon: Icons.settings, title: "Settings", onTap: () {}),
                  MenuItem(
                    icon: Icons.logout,
                    title: "Log out",
                    onTap: () => ref.read(sessionProvider.notifier).logout(),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Helper for dropdown items
  Widget _serverSubItem({required IconData icon, required String title, VoidCallback? onTap}) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: const Color(0xFF2D3748), // darker background for sub-items
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.white, size: 20),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 16)),
        onTap: onTap,
      ),
    );
  }
}

class MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;
  final VoidCallback? onTap;

  const MenuItem({
    super.key,
    required this.icon,
    required this.title,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: selected ? const Color(0xFF4F46E5) : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.white),
        title: Text(title, style: const TextStyle(color: Colors.white, fontSize: 18)),
        onTap: onTap,
      ),
    );
  }
}
