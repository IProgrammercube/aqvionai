import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/view/plan_notice.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_mobile.dart';
import 'package:aqvionai/features/dashboard/view/dashboard_web.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _planChecked = false;

  @override
  Widget build(BuildContext context) {
    // Once after the login: whoever can pay sees the plans if theirs ended.
    ref.listen(accountProvider, (_, next) {
      final account = next.value;
      if (account == null || _planChecked) return;
      _planChecked = true;
      if (!account.active && account.canPay) openBilling(context);
    });
    return MediaQuery.sizeOf(context).width >= 900
        ? const DashboardWeb()
        : const DashboardMobile();
  }
}
