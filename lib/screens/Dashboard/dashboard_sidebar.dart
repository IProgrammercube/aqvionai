import 'package:flutter/material.dart';

import '../terminal_screen.dart';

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

            // Logo + Brand Name
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  "assets/Cube.png",
                  height: 42,
                  width: 42,
                ),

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

                  MenuItem(
                    icon: Icons.dns,
                    title: "Servers",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.terminal,
                    title: "Terminal",
                    onTap: () {

                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) =>
                          const TerminalScreen(),
                        ),
                      );

                    },
                  ),

                  MenuItem(
                    icon: Icons.dock,
                    title: "Docker",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.cloud,
                    title: "Kubernetes",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.monitor_heart,
                    title: "Monitoring",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.folder,
                    title: "File Manager",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.article,
                    title: "Logs",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.settings,
                    title: "Services",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.rocket_launch,
                    title: "Deployments",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.people,
                    title: "Users & Roles",
                    onTap: () {},
                  ),

                  MenuItem(
                    icon: Icons.key,
                    title: "SSH Keys",
                    onTap: () {},
                  ),

                  const Divider(
                    color: Colors.white24,
                  ),

                  MenuItem(
                    icon: Icons.settings,
                    title: "Settings",
                    onTap: () {},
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

        onTap: onTap,

      ),

    );

  }
}