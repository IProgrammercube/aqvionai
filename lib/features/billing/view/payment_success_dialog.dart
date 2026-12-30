import 'package:flutter/material.dart';

import 'package:aqvionai/features/billing/view/payment_panel.dart';
import 'package:aqvionai/features/billing/view_model/payment_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Tells that a payment has arrived. Returns true if the user wants to see the
/// payment history, which is offered only with [canShowHistory].
class PaymentSuccessDialog extends StatelessWidget {
  const PaymentSuccessDialog(this.payment,
      {super.key, required this.canShowHistory});

  final PaymentPaid payment;
  final bool canShowHistory;

  @override
  Widget build(BuildContext context) => Theme(
        data: serversTheme,
        child: AlertDialog(
          backgroundColor: Colors.white,
          icon: const Icon(Icons.check_circle_rounded,
              color: Color(0xFF15803D), size: 60),
          title: const Text("Payment successful"),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Text(
              "Thank you. Your ${payment.tier.label} plan is active"
              "${payment.coversUntil == null ? "" : " until "
                  "${formatDay(payment.coversUntil!)}"}.\n\n$testPaymentNote",
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: serversText, fontSize: 15, height: 1.45),
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            if (canShowHistory)
              OutlinedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Payment history"),
              ),
            FilledButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text("OK"),
            ),
          ],
        ),
      );
}
