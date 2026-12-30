import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/access/view/access_bell.dart';
import 'package:aqvionai/features/auth/model/registration.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/billing/view/plan_notice.dart';
import 'package:aqvionai/features/profile/view/profile_screen.dart';

const _text = Color(0xFF111827);
const _mutedText = Color(0xFF4B5563);

typedef _Colors = ({Color text, Color background});

const _blue = (text: Color(0xFF1D4ED8), background: Color(0xFFDBEAFE));
const _indigo = (text: Color(0xFF4338CA), background: Color(0xFFEEF2FF));
const _grey = (text: Color(0xFF475569), background: Color(0xFFF1F5F9));
const _amber = (text: Color(0xFF92400E), background: Color(0xFFFEF3C7));
const _red = (text: Color(0xFFB91C1C), background: Color(0xFFFEE2E2));

/// Who is signed in and with which plan.
class DashboardHeader extends ConsumerWidget {
  const DashboardHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider);
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: 74),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE5E7EB))),
      ),
      child: switch (account) {
        AsyncValue(:final value?) => _content(context, value),
        AsyncError() => Row(
          children: [
            const Expanded(
              child: Text(
                "Your account can't be shown right now.",
                style: TextStyle(color: _mutedText),
              ),
            ),
            TextButton(
              onPressed: () => ref.invalidate(accountProvider),
              child: const Text(
                "Try again",
                style: TextStyle(color: Color(0xFF4F46E5)),
              ),
            ),
          ],
        ),
        _ => null,
      },
    );
  }

  Widget _content(BuildContext context, Account account) {
    final name = account.name ?? account.username;
    final details = [
      ?account.company,
      if (account.name != null) account.username,
    ].join(" · ");
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Tooltip(
          message: "My Profile",
          child: InkWell(
            onTap: () => openProfile(Navigator.of(context)),
            borderRadius: BorderRadius.circular(24),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 21,
                  backgroundColor: const Color(0xFF4F46E5),
                  child: Text(
                    name.characters.first.toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (details.isNotEmpty)
                        Text(
                          details,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _mutedText,
                            fontSize: 13,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          runSpacing: 8,
          children: [
            if (account.canManageUsers)
              const AccessBell()
            else if (!account.canManageServers)
              const DecisionBell(),
            switch (account.plan) {
              Plan.trial when account.paid => const _Tag("Solo", _indigo),
              Plan.trial => const _Tag("Free trial", _blue),
              Plan.enterprise => const _Tag("Enterprise", _indigo),
              null => const _Tag("No limits", _grey),
            },
            if (account.role case final role?) _Tag(role.label, _grey),
            if (_timeLeft(account) case final tag?)
              account.canPay
                  ? Tooltip(
                      message: "Plan & Billing",
                      child: InkWell(
                        onTap: () => openBilling(context),
                        borderRadius: BorderRadius.circular(20),
                        child: tag,
                      ),
                    )
                  : tag,
          ],
        ),
      ],
    );
  }

  Widget? _timeLeft(Account account) {
    // The backend decides whether the plan has ended, by its own clock.
    if (!account.active) return const _Tag("Ended", _red);
    final end = account.expiresAt;
    if (end == null) return null;
    final days = daysLeft(end);
    return _Tag(
      days <= 1 ? "Last day" : "$days days left",
      days <= 3 ? _amber : _grey,
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.label, this.colors);

  final String label;
  final _Colors colors;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: colors.background,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: colors.text,
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}
