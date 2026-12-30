import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/view/billing_screen.dart';

void openBilling(BuildContext context) => Navigator.push(
    context, MaterialPageRoute(builder: (_) => const BillingScreen()));

/// Whole days left, counting a started one. Zero or less once it is over.
int daysLeft(DateTime end) =>
    (end.difference(DateTime.now()).inMinutes / (24 * 60)).ceil();

/// Bar on the dashboard in the last week of a plan and after its end. Nothing
/// is shown for an account without a plan.
class PlanNotice extends ConsumerWidget {
  const PlanNotice({super.key});

  static const _reminderDays = 7;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    final text = account == null ? null : _text(account);
    if (account == null || text == null) return const SizedBox.shrink();
    final colors = account.active
        ? (const Color(0xFF92400E), const Color(0xFFFEF3C7))
        : (const Color(0xFFB91C1C), const Color(0xFFFEE2E2));
    return Container(
      width: double.infinity,
      color: colors.$2,
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 6,
        children: [
          Text(
            account.canPay
                ? text
                : "$text Please ask the admin of your organisation.",
            style: TextStyle(color: colors.$1, fontWeight: FontWeight.w600),
          ),
          if (account.canPay)
            FilledButton(
              onPressed: () => openBilling(context),
              style: FilledButton.styleFrom(
                  backgroundColor: colors.$1, foregroundColor: Colors.white),
              child: Text(account.paid ? "Renew" : "Choose a plan"),
            ),
        ],
      ),
    );
  }

  String? _text(Account account) {
    final plan = account.paid ? "plan" : "free trial";
    if (!account.active) {
      return "Your $plan has ended. Your servers are kept, but you can't "
          "connect to them.";
    }
    final end = account.expiresAt;
    if (end == null) return null;
    final days = daysLeft(end);
    if (days > _reminderDays) return null;
    if (days <= 0) {
      return "Your $plan has ended. Connecting stops in a few days.";
    }
    return days == 1
        ? "Your $plan ends within a day."
        : "Your $plan ends in $days days.";
  }
}
