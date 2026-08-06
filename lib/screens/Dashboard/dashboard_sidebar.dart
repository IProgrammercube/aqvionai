import 'package:flutter/material.dart';

class DashboardSidebar extends StatelessWidget {
  const DashboardSidebar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      color: const Color(0xFF1F2937),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 30),

            const Text(
              "Aqvion AI",
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 30),

            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                children: const [
                  MenuItem(
                    icon: Icons.dashboard,
                    title: "Dashboard",
                    selected: true,
                  ),

                  MenuItem(
                    icon: Icons.dns,
                    title: "Servers",
                  ),

                  MenuItem(
                    icon: Icons.terminal,
                    title: "Terminal",
                  ),

                  MenuItem(
                    icon: Icons.dock,
                    title: "Docker",
                  ),

                  MenuItem(
                    icon: Icons.cloud,
                    title: "Kubernetes",
                  ),

                  MenuItem(
                    icon: Icons.monitor_heart,
                    title: "Monitoring",
                  ),

                  MenuItem(
                    icon: Icons.folder,
                    title: "File Manager",
                  ),

                  MenuItem(
                    icon: Icons.article,
                    title: "Logs",
                  ),

                  MenuItem(
                    icon: Icons.settings,
                    title: "Services",
                  ),

                  MenuItem(
                    icon: Icons.rocket_launch,
                    title: "Deployments",
                  ),

                  MenuItem(
                    icon: Icons.people,
                    title: "Users & Roles",
                  ),

                  MenuItem(
                    icon: Icons.key,
                    title: "SSH Keys",
                  ),

                  Divider(
                    color: Colors.white24,
                  ),

                  MenuItem(
                    icon: Icons.settings,
                    title: "Settings",
                  ),

                  SizedBox(height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class MenuItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final bool selected;

  const MenuItem({
    super.key,
    required this.icon,
    required this.title,
    this.selected = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: selected
            ? const Color(0xFF4F46E5)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(
          icon,
          color: Colors.white,
        ),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
          ),
        ),
        onTap: () {},
      ),
    );
  }
}