import 'package:flutter/material.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Whether a request waits, or how it was decided.
class AccessStatusTag extends StatelessWidget {
  const AccessStatusTag(this.status, {super.key});

  final ServerAccess status;

  @override
  Widget build(BuildContext context) {
    final (label, text, background) = switch (status) {
      ServerAccess.approved => (
          "Approved",
          const Color(0xFF15803D),
          const Color(0xFFDCFCE7)
        ),
      ServerAccess.declined => (
          "Disapproved",
          const Color(0xFFB91C1C),
          const Color(0xFFFEE2E2)
        ),
      _ => ("Waiting", const Color(0xFF92400E), const Color(0xFFFEF3C7)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
          color: background, borderRadius: BorderRadius.circular(20)),
      child: Text(label,
          style: TextStyle(
              color: text, fontSize: 12.5, fontWeight: FontWeight.w600)),
    );
  }
}

/// A labelled line of a request.
class AccessDetail extends StatelessWidget {
  const AccessDetail(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 76,
              child: Text(label,
                  style: const TextStyle(color: serversMutedText)),
            ),
            Expanded(
              child: SelectableText(value,
                  style: const TextStyle(color: serversText)),
            ),
          ],
        ),
      );
}

/// Shown instead of the requests when they can't be loaded.
class AccessLoadError extends StatelessWidget {
  const AccessLoadError(this.error, {super.key, required this.onRetry});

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
