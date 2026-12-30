import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/billing/view/plan_notice.dart';
import 'package:aqvionai/features/billing/view_model/billing_provider.dart';
import 'package:aqvionai/features/profile/view/profile_widgets.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

void openProfile(NavigatorState navigator) =>
    navigator.push(MaterialPageRoute(builder: (_) => const ProfileScreen()));

/// The signed-in user: details, subscription and payment history. The last is
/// only for whoever pays.
class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Theme(
    data: serversTheme,
    child: Scaffold(
      appBar: AppBar(title: const Text("My Profile")),
      body: switch (ref.watch(accountProvider)) {
        AsyncValue(value: final account?) => _content(context, account),
        AsyncError(:final error) => BillingLoadError(
          error,
          onRetry: () => ref.invalidate(accountProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    ),
  );

  Widget _content(BuildContext context, Account account) {
    final left = [ProfileDetails(account), ProfileAccess(account)];
    final right = [
      CurrentPlan(
        account,
        title: "Subscription",
        action: account.canPay
            ? Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: () => openBilling(context),
                  child: Text(
                    account.paid ? "Renew or change plan" : "Choose a plan",
                  ),
                ),
              )
            : account.plan == null
            ? null
            : const Text(
                "Only the admin of your organisation can see "
                "the payments and pay the plan.",
                style: TextStyle(color: serversMutedText),
              ),
      ),
      if (account.canPay) const _History(),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: LayoutBuilder(
            builder: (context, box) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                ProfileBanner(account),
                ProfileFigures(account),
                if (box.maxWidth < 820) ...[
                  ...right,
                  ...left,
                ] else
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 18,
                    children: [
                      Expanded(flex: 2, child: _column(left)),
                      Expanded(flex: 3, child: _column(right)),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _column(List<Widget> children) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 18,
    children: children,
  );
}

class _History extends ConsumerWidget {
  const _History();

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(billingProvider)) {
        AsyncValue(value: final billing?) => PaymentHistory(billing.payments),
        AsyncError(:final error) => BillingLoadError(
          error,
          onRetry: () => ref.invalidate(billingProvider),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      };
}
