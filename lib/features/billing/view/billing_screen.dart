import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view/company_steps.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/model/billing.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/billing/view/payment_panel.dart';
import 'package:aqvionai/features/billing/view_model/billing_provider.dart';
import 'package:aqvionai/features/billing/view_model/payment_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Plan & Billing: the current plan, paying for one, and earlier payments.
class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loaded = (ref.watch(accountProvider), ref.watch(billingProvider));
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text("Plan & Billing")),
        body: switch (loaded) {
          (AsyncValue(value: final account?), AsyncValue(value: final billing?)) =>
            _Content(account, billing),
          (AsyncError(:final error), _) || (_, AsyncError(:final error)) =>
            BillingLoadError(error, onRetry: () {
              ref.invalidate(accountProvider);
              ref.invalidate(billingProvider);
            }),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _Content extends ConsumerStatefulWidget {
  const _Content(this.account, this.billing);

  final Account account;
  final Billing billing;

  @override
  ConsumerState<_Content> createState() => _ContentState();
}

class _ContentState extends ConsumerState<_Content> {
  late Tier? _tier = widget.account.tier ??
      (widget.billing.offers.length == 1
          ? widget.billing.offers.single.tier
          : null);

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) ref.read(paymentViewModelProvider.notifier).clearResult();
    });
  }

  @override
  Widget build(BuildContext context) {
    final offers = widget.billing.offers;
    final chosen = offers.where((offer) => offer.tier == _tier).firstOrNull;
    final payment = ref.watch(paymentViewModelProvider);
    final isPaying = payment is PaymentStarting || payment is PaymentWaiting;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                CurrentPlan(widget.account),
                BillingPanel(
                  title: widget.account.paid
                      ? "Renew or change your plan"
                      : "Choose your plan",
                  children: [
                    const Text(
                      "You pay for 30 days at a time. They are added to the "
                      "days you have left, and nothing is renewed by itself.",
                      style: TextStyle(color: serversMutedText, height: 1.45),
                    ),
                    TierCards(
                      tiers: [for (final offer in offers) offer.tier],
                      prices: {
                        for (final offer in offers)
                          offer.tier: formatRupees(offer.amount),
                      },
                      selected: _tier,
                      onSelected: isPaying
                          ? null
                          : (tier) => setState(() => _tier = tier),
                    ),
                    if (widget.billing.paymentsEnabled)
                      PaymentPanel(
                        payLabel: chosen == null
                            ? "Choose a plan first"
                            : "Pay ${formatRupees(chosen.amount)} for "
                                "${chosen.tier.label}",
                        onPay: chosen == null
                            ? null
                            : () => ref
                                .read(paymentViewModelProvider.notifier)
                                .pay(chosen.tier),
                      )
                    else
                      const Text(
                        "Payments are not set up yet. Please try again later.",
                        style: TextStyle(
                            color: Color(0xFF92400E),
                            fontWeight: FontWeight.w600),
                      ),
                  ],
                ),
                PaymentHistory(widget.billing.payments),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
