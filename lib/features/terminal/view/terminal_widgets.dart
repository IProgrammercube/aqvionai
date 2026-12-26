import 'package:flutter/material.dart';
import 'package:xterm/xterm.dart' show TerminalKey;

import 'package:aqvionai/features/terminal/view/terminal_theme.dart';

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
  const TerminalEmptyMessage({super.key});

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SingleChildScrollView(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: 12,
          children: [
            Icon(Icons.terminal_rounded, size: 44, color: terminalAccent),
            Text(
              'Choose a key file and connect to start.',
              textAlign: TextAlign.center,
              style: TextStyle(color: terminalMuted, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }
}

/// Keys that phone keyboards lack.
class TerminalKeyBar extends StatelessWidget {
  const TerminalKeyBar({
    super.key,
    required this.ctrlArmed,
    required this.onKey,
    required this.onCtrl,
    required this.onPaste,
  });

  /// Whether Ctrl applies to the next letter.
  final bool ctrlArmed;
  final ValueChanged<TerminalKey> onKey;
  final VoidCallback onCtrl;
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      decoration: const BoxDecoration(
        color: terminalSurface,
        border: Border(top: BorderSide(color: terminalLine)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _text('Esc', () => onKey(TerminalKey.escape)),
          _text('Tab', () => onKey(TerminalKey.tab)),
          _text('Ctrl', onCtrl, isOn: ctrlArmed),
          _icon(Icons.arrow_upward_rounded, 'Up',
              () => onKey(TerminalKey.arrowUp)),
          _icon(Icons.arrow_downward_rounded, 'Down',
              () => onKey(TerminalKey.arrowDown)),
          _icon(Icons.arrow_back_rounded, 'Left',
              () => onKey(TerminalKey.arrowLeft)),
          _icon(Icons.arrow_forward_rounded, 'Right',
              () => onKey(TerminalKey.arrowRight)),
          _icon(Icons.content_paste_rounded, 'Paste', onPaste),
        ],
      ),
    );
  }

  // The buttons must not take the focus, or the keyboard would close.
  Widget _text(String label, VoidCallback onPressed, {bool isOn = false}) =>
      ExcludeFocus(
        child: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: isOn ? terminalBackground : terminalText,
            backgroundColor: isOn ? terminalAccent : null,
            minimumSize: const Size(52, 44),
          ),
          onPressed: onPressed,
          child: Text(label),
        ),
      );

  Widget _icon(IconData icon, String tooltip, VoidCallback onPressed) =>
      ExcludeFocus(
        child: IconButton(
          icon: Icon(icon, size: 19, color: terminalText),
          tooltip: tooltip,
          onPressed: onPressed,
        ),
      );
}
