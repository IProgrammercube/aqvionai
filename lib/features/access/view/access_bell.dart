import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/view/access_requests_screen.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';

/// Tells an admin how many access requests wait, and opens them.
class AccessBell extends ConsumerWidget {
  const AccessBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(waitingRequestsProvider);
    return IconButton(
      tooltip: switch (waiting) {
        0 => "Access requests",
        1 => "1 access request is waiting",
        _ => "$waiting access requests are waiting",
      },
      icon: Badge(
        isLabelVisible: waiting > 0,
        label: Text("$waiting"),
        backgroundColor: const Color(0xFFDC2626),
        textColor: Colors.white,
        child: Icon(
          waiting > 0
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
          color: const Color(0xFF4338CA),
        ),
      ),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const AccessRequestsScreen()),
      ),
    );
  }
}
