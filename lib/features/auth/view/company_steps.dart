import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Samples, until the owner has decided on plans and prices. The backend has
/// its own list, which decides what is really charged.
const _tiers = [
  (
    tier: Tier.solo,
    name: "Solo",
    audience: "For one person",
    price: "₹1",
    benefits: [
      "Up to 5 servers",
      "Your own servers and keys",
      "Terminal, files and live activity",
    ],
  ),
  (
    tier: Tier.alpha,
    name: "Alpha",
    audience: "For small teams",
    price: "₹2",
    benefits: [
      "Up to 5 servers",
      "Up to 3 users",
      "Terminal, files and live activity",
      "Email support",
    ],
  ),
  (
    tier: Tier.beta,
    name: "Beta",
    audience: "For growing companies",
    price: "₹3",
    benefits: [
      "Up to 25 servers",
      "Up to 15 users",
      "Everything in Alpha",
      "Groups and roles",
      "Priority support",
    ],
  ),
  (
    tier: Tier.gamma,
    name: "Gamma",
    audience: "For large companies",
    price: "₹5",
    benefits: [
      "Unlimited servers",
      "Unlimited users",
      "Everything in Beta",
      "Record of all actions",
      "Personal contact",
    ],
  ),
];

const _bodyStyle =
    TextStyle(color: serversMutedText, fontSize: 14, height: 1.5);

class _Title extends StatelessWidget {
  const _Title(this.step, this.title);

  final String step;
  final String title;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            step,
            style: const TextStyle(
                color: serversPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
                color: serversText, fontSize: 27, fontWeight: FontWeight.bold),
          ),
        ],
      );
}

/// Asks for the code sent by email. The backend sends no codes yet, so the
/// step can only be skipped.
class EmailCodeStep extends StatelessWidget {
  const EmailCodeStep({
    super.key,
    required this.email,
    required this.onBack,
    required this.onSkip,
  });

  final String email;
  final VoidCallback onBack;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context) => Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 480),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: serversLine),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 18,
            children: [
              const _Title("Step 2 of 3", "Confirm your email"),
              Text("Enter the 6-digit code for $email.", style: _bodyStyle),
              TextField(
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: serversText,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 12),
                decoration: const InputDecoration(hintText: "000000"),
              ),
              const Text(
                "Codes are not sent yet, so skip this step for now.",
                style: _bodyStyle,
              ),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 12,
                runSpacing: 12,
                children: [
                  TextButton(onPressed: onBack, child: const Text("Back")),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      const OutlinedButton(
                          onPressed: null, child: Text("Verify")),
                      FilledButton(
                          onPressed: onSkip, child: const Text("Skip for now")),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
}

/// Choice of the paid plan. It is paid after the registration, or later.
class TierStep extends StatelessWidget {
  const TierStep({
    super.key,
    required this.selected,
    required this.onSelected,
    required this.onBack,
    required this.onFinish,
    this.isLoading = false,
    this.error,
  });

  final Tier? selected;
  final ValueChanged<Tier> onSelected;
  final VoidCallback onBack;
  final VoidCallback onFinish;
  final bool isLoading;
  final String? error;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _Title("Step 3 of 3", "Choose your plan"),
          const SizedBox(height: 4),
          const Text(
            "Sample plans and prices. You can pay after this step or later.",
            style: _bodyStyle,
          ),
          const SizedBox(height: 20),
          TierCards(
            tiers: const [Tier.alpha, Tier.beta, Tier.gamma],
            selected: selected,
            onSelected: isLoading ? null : onSelected,
          ),
          if (error case final error?)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                error,
                style: TextStyle(
                    color: serversTheme.colorScheme.error, fontSize: 13.5),
              ),
            ),
          const SizedBox(height: 20),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: 12,
            runSpacing: 12,
            children: [
              TextButton(
                  onPressed: isLoading ? null : onBack,
                  child: const Text("Back")),
              FilledButton(
                onPressed: isLoading || selected == null ? null : onFinish,
                child: const Text("Finish registration"),
              ),
            ],
          ),
        ],
      );
}

/// Plans to choose from, side by side when there is room.
class TierCards extends StatelessWidget {
  const TierCards({
    super.key,
    required this.tiers,
    required this.selected,
    required this.onSelected,
    this.prices = const {},
  });

  final List<Tier> tiers;
  final Tier? selected;

  /// Null while nothing can be chosen.
  final ValueChanged<Tier>? onSelected;

  /// Prices from the backend, instead of the samples.
  final Map<Tier, String> prices;

  @override
  Widget build(BuildContext context) {
    final cards = [
      for (final tier in _tiers)
        if (tiers.contains(tier.tier)) _card(tier),
    ];
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth < 760
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 14,
              children: cards,
            )
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [for (final card in cards) Expanded(child: card)],
              ),
            ),
    );
  }

  Widget _card(
      ({
        Tier tier,
        String name,
        String audience,
        String price,
        List<String> benefits,
      }) tier) {
    final isSelected = tier.tier == selected;
    return Semantics(
      button: true,
      selected: isSelected,
      child: Material(
        color: isSelected ? const Color(0xFFEEF2FF) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
              color: isSelected ? serversPrimary : serversLine, width: 1.8),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onSelected == null ? null : () => onSelected!(tier.tier),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        tier.name,
                        style: const TextStyle(
                            color: serversText,
                            fontSize: 19,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_off_rounded,
                      color:
                          isSelected ? serversPrimary : const Color(0xFF9CA3AF),
                    ),
                  ],
                ),
                Text(tier.audience, style: _bodyStyle),
                const SizedBox(height: 14),
                Text.rich(
                  TextSpan(
                    text: prices[tier.tier] ?? tier.price,
                    style: const TextStyle(
                        color: serversText,
                        fontSize: 28,
                        fontWeight: FontWeight.bold),
                    children: const [
                      TextSpan(
                        text: " / 30 days",
                        style: TextStyle(
                            color: serversMutedText,
                            fontSize: 14,
                            fontWeight: FontWeight.normal),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final benefit in tier.benefits)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: Row(
                      children: [
                        const Icon(Icons.check_rounded,
                            size: 17, color: Color(0xFF15803D)),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            benefit,
                            style: const TextStyle(
                                color: serversText, fontSize: 13.5),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
