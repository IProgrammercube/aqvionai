import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';

/// Readable on the background of the current theme.
Color connectionStatusColor(BuildContext context, ConnectionStatus status) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return switch (status) {
    ConnectionStatus.connected =>
      isDark ? const Color(0xFF4ADE80) : const Color(0xFF15803D),
    ConnectionStatus.connecting =>
      isDark ? const Color(0xFFFBBF24) : const Color(0xFFB45309),
    ConnectionStatus.disconnected =>
      Theme.of(context).colorScheme.onSurfaceVariant,
  };
}

class ConnectionStatusBadge extends StatelessWidget {
  const ConnectionStatusBadge({super.key, required this.status});

  final ConnectionStatus status;

  @override
  Widget build(BuildContext context) {
    final color = connectionStatusColor(context, status);
    final label = switch (status) {
      ConnectionStatus.connected => 'Connected',
      ConnectionStatus.connecting => 'Connecting',
      ConnectionStatus.disconnected => 'Offline',
    };
    return Container(
      margin: const EdgeInsets.only(right: 4),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 6,
        children: [
          Icon(Icons.circle, size: 8, color: color),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class ConnectionNoticeBar extends StatelessWidget {
  const ConnectionNoticeBar({super.key, required this.notice});

  final ConnectionNotice notice;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final color = notice.isError ? colors.error : colors.onSurfaceVariant;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 10,
        children: [
          Icon(
              notice.isError
                  ? Icons.error_outline_rounded
                  : Icons.info_outline_rounded,
              size: 18,
              color: color),
          Expanded(
              child: SelectableText(notice.text,
                  style: TextStyle(color: color, fontSize: 13.5))),
        ],
      ),
    );
  }
}

/// Returns true if the user trusts the server's new identity.
class ChangedIdentityDialog extends StatelessWidget {
  const ChangedIdentityDialog(
      {super.key, required this.host, required this.fingerprint});

  final String host;
  final String fingerprint;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: Icon(Icons.gpp_maybe_outlined,
          color: Theme.of(context).colorScheme.error),
      title: const Text('Server identity changed'),
      content: SelectableText(
        '$host is not identifying itself as the server you connected to '
        'before.\n\nThis is expected if you rebuilt the server, or if its '
        'address now belongs to another of your servers. Otherwise someone '
        'may be intercepting the connection, so do not continue.\n\n'
        'New identity:\n$fingerprint',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Trust and connect',
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
