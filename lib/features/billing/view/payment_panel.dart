import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/billing/view_model/payment_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

const testPaymentNote = "Test payment: no money is charged.";

const _months = [
  "January", "February", "March", "April", "May", "June", "July", //
  "August", "September", "October", "November", "December",
];

String formatDay(DateTime time) {
  final day = time.toLocal();
  return "${day.day} ${_months[day.month - 1]} ${day.year}";
}

/// The pay button, and what happens after it was pressed.
class PaymentPanel extends ConsumerWidget {
  const PaymentPanel({
    super.key,
    required this.payLabel,
    required this.onPay,
    this.paidText = "Your plan is active",
    this.other,
  });

  final String payLabel;

  /// Null while paying is not possible.
  final VoidCallback? onPay;
  final String paidText;

  /// Another button beside the pay button.
  final Widget? other;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final viewModel = ref.read(paymentViewModelProvider.notifier);
    return switch (ref.watch(paymentViewModelProvider)) {
      PaymentIdle(:final error) => _payButton(error: error),
      PaymentStarting() => _payButton(isStarting: true),
      PaymentWaiting(:final browserOpened) => _Notice(
          color: const Color(0xFFEEF2FF),
          leading: const SizedBox.square(
              dimension: 24, child: CircularProgressIndicator(strokeWidth: 3)),
          title: "Waiting for your payment…",
          text: browserOpened
              ? "Pay on the page in your browser. This page continues by "
                  "itself once the payment has arrived."
              : "The browser could not be opened. Try to open the payment "
                  "page again.",
          actions: [
            OutlinedButton(
                onPressed: viewModel.openPage,
                child: const Text("Open the payment page again")),
            TextButton(
                onPressed: viewModel.stop, child: const Text("Cancel")),
          ],
        ),
      PaymentPaid(:final coversUntil) => _Notice(
          color: const Color(0xFFDCFCE7),
          leading: const Icon(Icons.check_circle_rounded,
              color: Color(0xFF15803D), size: 28),
          title: "Payment successful",
          text: coversUntil == null
              ? "$paidText."
              : "$paidText until ${formatDay(coversUntil)}.",
          actions: [?other],
        ),
    };
  }

  Widget _payButton({String? error, bool isStarting = false}) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          if (error != null)
            Text(error,
                style: TextStyle(
                    color: serversTheme.colorScheme.error, fontSize: 14)),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              FilledButton.icon(
                onPressed: isStarting ? null : onPay,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: Text(isStarting
                    ? "Opening…"
                    : error == null
                        ? payLabel
                        : "Try again"),
              ),
              ?other,
            ],
          ),
          const Text(
            "The secure page of Razorpay opens in your browser. "
            "$testPaymentNote",
            style: TextStyle(color: serversMutedText, fontSize: 13),
          ),
        ],
      );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.color,
    required this.leading,
    required this.title,
    required this.text,
    required this.actions,
  });

  final Color color;
  final Widget leading;
  final String title;
  final String text;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
            color: color, borderRadius: BorderRadius.circular(12)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 16,
          children: [
            leading,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 6,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: serversText,
                          fontSize: 16,
                          fontWeight: FontWeight.bold)),
                  Text(text,
                      style: const TextStyle(
                          color: serversText, fontSize: 14, height: 1.45)),
                  if (actions.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                          spacing: 12, runSpacing: 8, children: actions),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
}
