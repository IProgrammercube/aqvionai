import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';

/// Fills a tab until its server is connected for the first time.
class ServerConnectingView extends StatelessWidget {
  const ServerConnectingView({
    super.key,
    required this.serverName,
    required this.status,
    required this.notice,
    required this.needsKey,
    required this.onChooseKey,
    required this.onConnect,
  });

  final String serverName;
  final ConnectionStatus status;
  final ConnectionNotice? notice;

  /// Whether the user must choose a key file first.
  final bool needsKey;
  final VoidCallback onChooseKey;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 16,
            children: [
              if (notice case final notice?) ConnectionNoticeBar(notice: notice),
              if (status == ConnectionStatus.connecting) ...[
                const CircularProgressIndicator(),
                Text('Connecting to $serverName...'),
              ] else if (needsKey) ...[
                Text(
                  'No SSH key is stored for $serverName. Choose its key file '
                  'to connect.',
                  textAlign: TextAlign.center,
                ),
                FilledButton.icon(
                  icon: const Icon(Icons.key_rounded, size: 18),
                  label: const Text('Choose key'),
                  onPressed: onChooseKey,
                ),
              ] else if (notice != null)
                FilledButton(
                  onPressed: onConnect,
                  child: const Text('Try again'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
