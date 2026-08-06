import 'package:flutter/material.dart';

import 'dashboard_mobile.dart';
import 'dashboard_web.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;

    if (width >= 900) {
      return const DashboardWeb();
    } else {
      return const DashboardMobile();
    }
  }
}