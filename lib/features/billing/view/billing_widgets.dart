import 'package:flutter/material.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/billing/model/billing.dart';
import 'package:aqvionai/features/billing/view/payment_panel.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

String formatRupees(int paise) => paise % 100 == 0
    ? "₹${paise ~/ 100}"
    : "₹${(paise / 100).toStringAsFixed(2)}";

/// Which plan is active, and until when.
class CurrentPlan extends StatelessWidget {
  const CurrentPlan(
    this.account, {
    super.key,
    this.title = "Current plan",
    this.action,
  });

  final Account account;
  final String title;

  /// Shown below, such as a button to pay.
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final end = account.expiresAt;
    final name = account.plan == null
        ? "No limits"
        : account.paid
        ? account.tier!.label
        : account.plan == Plan.trial
        ? "Free trial"
        : "Not paid yet";
    final details = !account.active
        ? "Ended${end == null ? "" : " on ${formatDay(end)}"}. Your servers "
              "are kept; pay to connect to them again."
        : account.plan == null
        ? "This account needs no plan, so there is nothing to pay."
        : end == null
        ? "Your organisation can use the app. No end date is set."
        : end.isBefore(DateTime.now())
        ? "Ended on ${formatDay(end)}. You have a few extra days to "
              "pay before connecting stops."
        : "Active until ${formatDay(end)}.";
    return BillingPanel(
      title: title,
      children: [
        Row(
          spacing: 14,
          children: [
            Icon(
              account.active
                  ? Icons.verified_rounded
                  : Icons.error_outline_rounded,
              color: account.active
                  ? const Color(0xFF15803D)
                  : serversTheme.colorScheme.error,
              size: 34,
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      color: serversText,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    details,
                    style: const TextStyle(
                      color: serversMutedText,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        ?action,
      ],
    );
  }
}

/// Earlier payments, newest first.
class PaymentHistory extends StatelessWidget {
  const PaymentHistory(this.payments, {super.key});

  final List<PastPayment> payments;

  @override
  Widget build(BuildContext context) => BillingPanel(
    title: "Payment history",
    children: [
      if (payments.isEmpty)
        const Text(
          "Nothing has been paid yet.",
          style: TextStyle(color: serversMutedText),
        ),
      for (final payment in payments) _PastPaymentRow(payment),
    ],
  );
}

class _PastPaymentRow extends StatelessWidget {
  const _PastPaymentRow(this.payment);

  final PastPayment payment;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Icon(Icons.receipt_long_rounded, color: serversPrimary),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${payment.tier.label}, paid ${formatDay(payment.paidAt)}",
              style: const TextStyle(
                color: serversText,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              "Until ${formatDay(payment.coversUntil)} · Test payment",
              style: const TextStyle(color: serversMutedText, fontSize: 13),
            ),
          ],
        ),
      ),
      Text(
        formatRupees(payment.amount),
        style: const TextStyle(color: serversText, fontWeight: FontWeight.bold),
      ),
    ],
  );
}

/// A white area with a title.
class BillingPanel extends StatelessWidget {
  const BillingPanel({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: serversLine),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: serversText,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        ...children,
      ],
    ),
  );
}

/// Shown when the plan or the payments can't be loaded.
class BillingLoadError extends StatelessWidget {
  const BillingLoadError(this.error, {super.key, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 16,
        children: [
          Text(
            switch (error) {
              ApiException(:final message) => message,
              _ => "Something went wrong.",
            },
            textAlign: TextAlign.center,
            style: const TextStyle(color: serversMutedText, fontSize: 16),
          ),
          FilledButton(onPressed: onRetry, child: const Text("Try again")),
        ],
      ),
    ),
  );
}
