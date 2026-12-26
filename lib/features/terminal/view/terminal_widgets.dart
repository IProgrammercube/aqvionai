import 'package:flutter/material.dart';

import 'package:aqvionai/features/terminal/view/terminal_theme.dart';
import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';

class TerminalStatusBadge extends StatelessWidget {
  const TerminalStatusBadge({super.key, required this.status});

  final TerminalStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      TerminalStatus.connected => ('Connected', terminalGreen),
      TerminalStatus.connecting => ('Connecting', terminalAmber),
      TerminalStatus.disconnected => ('Offline', terminalMuted),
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

/// The server's details and key. Must be inside a [Form].
class ConnectionCard extends StatelessWidget {
  const ConnectionCard({
    super.key,
    required this.host,
    required this.port,
    required this.username,
    required this.keyName,
    required this.isConnecting,
    required this.onPickKey,
    required this.onConnect,
  });

  final TextEditingController host;
  final TextEditingController port;
  final TextEditingController username;
  final String? keyName;
  final bool isConnecting;
  final VoidCallback onPickKey;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    final hostField = _field(host, 'Host / IP address');
    final portField = _field(port, 'Port', validator: (value) {
      final number = int.tryParse(value?.trim() ?? '');
      return number == null || number < 1 || number > 65535
          ? '1 to 65535'
          : null;
    });
    final usernameField = _field(username, 'Username');
    final keyButton = OutlinedButton.icon(
      icon: Icon(
        keyName == null ? Icons.key_off_outlined : Icons.key_rounded,
        size: 18,
        color: keyName == null ? terminalAmber : terminalGreen,
      ),
      label: Text(keyName ?? 'Choose key',
          maxLines: 1, overflow: TextOverflow.ellipsis),
      onPressed: isConnecting ? null : onPickKey,
    );
    final connectButton = FilledButton.icon(
      icon: isConnecting
          ? const SizedBox.square(
              dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.bolt_rounded, size: 18),
      label: Text(isConnecting ? 'Connecting...' : 'Connect'),
      onPressed: isConnecting ? null : onConnect,
    );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: terminalPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: terminalLine),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => constraints.maxWidth >= 860
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 10,
                children: [
                  Expanded(flex: 3, child: hostField),
                  SizedBox(width: 96, child: portField),
                  Expanded(flex: 2, child: usernameField),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 220),
                    child: keyButton,
                  ),
                  connectButton,
                ],
              )
            : Column(
                spacing: 10,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 10,
                    children: [
                      Expanded(child: hostField),
                      SizedBox(width: 92, child: portField),
                    ],
                  ),
                  usernameField,
                  Row(
                    spacing: 10,
                    children: [
                      Expanded(child: keyButton),
                      Expanded(child: connectButton),
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String label,
      {String? Function(String?)? validator}) {
    return TextFormField(
      controller: controller,
      enabled: !isConnecting,
      autocorrect: false,
      enableSuggestions: false,
      style: const TextStyle(color: terminalText, fontSize: 14),
      decoration: InputDecoration(labelText: label),
      validator: validator ??
          (value) => (value ?? '').trim().isEmpty ? 'Required' : null,
      onFieldSubmitted: (_) => onConnect(),
    );
  }
}

class TerminalEmptyMessage extends StatelessWidget {
  const TerminalEmptyMessage({super.key, required this.connected});

  final bool connected;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            const Icon(Icons.terminal_rounded, size: 44, color: terminalAccent),
            Text(
              connected
                  ? 'Ready. Type a command below.'
                  : 'Choose a key file and connect to start.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: terminalMuted, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Newest lines at the bottom. The list runs in reverse, so it stays at the
/// newest line by itself.
class TerminalOutput extends StatelessWidget {
  const TerminalOutput(
      {super.key, required this.lines, required this.controller});

  final List<TerminalLine> lines;
  final ScrollController controller;

  @override
  Widget build(BuildContext context) {
    return SelectionArea(
      child: Scrollbar(
        controller: controller,
        child: Align(
          alignment: Alignment.topLeft,
          child: ListView.builder(
            controller: controller,
            reverse: true,
            shrinkWrap: true,
            padding: const EdgeInsets.all(16),
            itemCount: lines.length,
            itemBuilder: (context, index) =>
                _line(lines[lines.length - 1 - index]),
          ),
        ),
      ),
    );
  }

  Widget _line(TerminalLine line) {
    if (line.kind == TerminalLineKind.command) {
      return Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 2),
        child: Text.rich(
          TextSpan(children: [
            TextSpan(
                text: '${line.directory} ',
                style: const TextStyle(color: terminalAccent)),
            const TextSpan(
                text: '\$ ', style: TextStyle(color: terminalGreen)),
            TextSpan(
                text: line.text,
                style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
          style: terminalMono,
        ),
      );
    }
    return Text(
      line.text,
      style: terminalMono.copyWith(
          color: switch (line.kind) {
        TerminalLineKind.info => terminalMuted,
        TerminalLineKind.success => terminalGreen,
        TerminalLineKind.error => terminalRed,
        _ => terminalText,
      }),
    );
  }
}

class CommandBar extends StatelessWidget {
  const CommandBar({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.login,
    required this.directory,
    required this.isRunning,
    required this.onSubmit,
    required this.onStop,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final String login;
  final String directory;
  final bool isRunning;
  final ValueChanged<String> onSubmit;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 8),
      decoration: const BoxDecoration(
        color: terminalSurface,
        border: Border(top: BorderSide(color: terminalLine)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$login  $directory',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: terminalMono.copyWith(color: terminalMuted, fontSize: 12),
          ),
          Row(
            children: [
              Text('\$',
                  style: terminalMono.copyWith(
                      color: terminalGreen, fontSize: 15)),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  autocorrect: false,
                  enableSuggestions: false,
                  style: terminalMono.copyWith(fontSize: 14.5),
                  decoration: const InputDecoration(
                    hintText: 'Enter command',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  onSubmitted: onSubmit,
                ),
              ),
              isRunning
                  ? IconButton(
                      icon: const Icon(Icons.stop_circle_outlined,
                          color: terminalRed),
                      tooltip: 'Stop command (Ctrl+C)',
                      onPressed: onStop,
                    )
                  : IconButton(
                      icon: const Icon(Icons.keyboard_return_rounded,
                          color: terminalAccent),
                      tooltip: 'Run command',
                      onPressed: () => onSubmit(controller.text),
                    ),
            ],
          ),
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
      icon: const Icon(Icons.gpp_maybe_outlined, color: terminalAmber),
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
          child: const Text('Trust and connect',
              style: TextStyle(color: terminalRed)),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
      ],
    );
  }
}
