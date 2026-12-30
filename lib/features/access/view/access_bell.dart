import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/view/access_requests_screen.dart';
import 'package:aqvionai/features/access/view/my_requests_screen.dart';
import 'package:aqvionai/features/access/view_model/access_requests_view_model.dart';

/// Tells an admin how many access requests wait, and opens them.
class AccessBell extends ConsumerWidget {
  const AccessBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final waiting = ref.watch(waitingRequestsProvider);
    return _Bell(
      count: waiting,
      tooltip: switch (waiting) {
        0 => "Access requests",
        1 => "1 access request is waiting",
        _ => "$waiting access requests are waiting",
      },
      screen: const AccessRequestsScreen(),
    );
  }
}

/// Tells a user how many of the own requests were decided, and opens them.
class DecisionBell extends ConsumerWidget {
  const DecisionBell({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final decisions = ref.watch(newDecisionsProvider);
    return _Bell(
      count: decisions,
      tooltip: switch (decisions) {
        0 => "My requests",
        1 => "1 request was decided",
        _ => "$decisions requests were decided",
      },
      screen: const MyRequestsScreen(),
    );
  }
}

class _Bell extends StatelessWidget {
  const _Bell(
      {required this.count, required this.tooltip, required this.screen});

  final int count;
  final String tooltip;
  final Widget screen;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: tooltip,
        icon: Badge(
          isLabelVisible: count > 0,
          label: Text("$count"),
          backgroundColor: const Color(0xFFDC2626),
          textColor: Colors.white,
          child: Icon(
            count > 0
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            color: const Color(0xFF4338CA),
          ),
        ),
        onPressed: () => Navigator.push(
            context, MaterialPageRoute(builder: (_) => screen)),
      );
}
