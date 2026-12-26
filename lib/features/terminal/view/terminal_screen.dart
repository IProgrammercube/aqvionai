import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/terminal/view/terminal_theme.dart';
import 'package:aqvionai/features/terminal/view/terminal_widgets.dart';
import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';

class TerminalScreen extends ConsumerStatefulWidget {
  const TerminalScreen({super.key, this.server});

  /// A saved server to connect to. Without one, the user enters the details.
  final SavedServer? server;

  @override
  ConsumerState<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends ConsumerState<TerminalScreen> {
  late final _host = TextEditingController(text: widget.server?.host);
  late final _port =
      TextEditingController(text: '${widget.server?.port ?? 22}');
  late final _username =
      TextEditingController(text: widget.server?.username ?? 'ec2-user');
  final _form = GlobalKey<FormState>();
  final _command = TextEditingController();
  final _commandFocus = FocusNode();
  final _scroll = ScrollController();

  final List<String> _history = [];
  int _historyIndex = 0;

  TerminalViewModel get _viewModel =>
      ref.read(terminalViewModelProvider.notifier);

  @override
  void initState() {
    super.initState();
    final server = widget.server;
    if (server == null) return;
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _viewModel.useSavedServer(server);
      if (server.sshKeyName != null) _connect();
    });
  }

  @override
  void dispose() {
    for (final controller in [_host, _port, _username, _command]) {
      controller.dispose();
    }
    _commandFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _connect({String? trustedFingerprint}) {
    if (!(_form.currentState?.validate() ?? false)) return;
    _viewModel.connect(
      host: _host.text.trim(),
      port: int.parse(_port.text.trim()),
      username: _username.text.trim(),
      trustedFingerprint: trustedFingerprint,
    );
  }

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    final trusted = await showDialog<bool>(
      context: context,
      builder: (context) => ChangedIdentityDialog(
          host: _host.text.trim(), fingerprint: fingerprint),
    );
    if (trusted == true && mounted) _connect(trustedFingerprint: fingerprint);
  }

  void _submit(String input) {
    final command = input.trim();
    _commandFocus.requestFocus();
    if (command.isEmpty || ref.read(terminalViewModelProvider).isRunning) {
      return;
    }
    _history.add(command);
    _historyIndex = _history.length;
    _command.clear();
    if (_scroll.hasClients) _scroll.jumpTo(0);
    _viewModel.execute(command);
  }

  /// Up and down arrows step through earlier commands; Ctrl+C stops one.
  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.arrowUp) {
      if (_historyIndex > 0) _showHistory(_historyIndex - 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown) {
      if (_historyIndex < _history.length) _showHistory(_historyIndex + 1);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyC &&
        HardwareKeyboard.instance.isControlPressed &&
        ref.read(terminalViewModelProvider).isRunning) {
      _viewModel.stop();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _showHistory(int index) {
    _historyIndex = index;
    final text = index < _history.length ? _history[index] : '';
    _command.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  Future<void> _copyOutput(List<TerminalLine> lines) async {
    await Clipboard.setData(ClipboardData(
        text: lines
            .map((line) => line.kind == TerminalLineKind.command
                ? '\$ ${line.text}'
                : line.text)
            .join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Output copied')));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(terminalViewModelProvider);
    ref.listen(terminalViewModelProvider.select((s) => s.changedFingerprint),
        (_, fingerprint) {
      if (fingerprint != null) _askAboutChangedIdentity(fingerprint);
    });
    ref.listen(terminalViewModelProvider.select((s) => s.status), (_, status) {
      if (status != TerminalStatus.connected) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _commandFocus.requestFocus();
      });
    });
    final connected = state.status == TerminalStatus.connected;

    return Theme(
      data: terminalTheme,
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.server?.name ?? 'Terminal'),
          actions: [
            TerminalStatusBadge(status: state.status),
            IconButton(
              icon: const Icon(Icons.copy_rounded, size: 20),
              tooltip: 'Copy output',
              onPressed:
                  state.lines.isEmpty ? null : () => _copyOutput(state.lines),
            ),
            IconButton(
              icon: const Icon(Icons.cleaning_services_outlined, size: 20),
              tooltip: 'Clear output',
              onPressed: state.lines.isEmpty ? null : _viewModel.clear,
            ),
            if (connected)
              IconButton(
                icon: const Icon(Icons.power_settings_new_rounded,
                    color: terminalRed),
                tooltip: 'Disconnect',
                onPressed: _viewModel.disconnect,
              ),
            const SizedBox(width: 8),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              spacing: 12,
              children: [
                if (!connected)
                  Form(
                    key: _form,
                    child: ConnectionCard(
                      host: _host,
                      port: _port,
                      username: _username,
                      keyName: state.keyName,
                      isConnecting: state.status == TerminalStatus.connecting,
                      onPickKey: _viewModel.pickKeyFile,
                      onConnect: _connect,
                    ),
                  ),
                Expanded(child: _panel(state, connected)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _panel(TerminalState state, bool connected) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: terminalPanel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: terminalLine),
      ),
      child: Column(
        children: [
          Expanded(
            child: state.lines.isEmpty
                ? TerminalEmptyMessage(connected: connected)
                : TerminalOutput(lines: state.lines, controller: _scroll),
          ),
          if (state.isRunning) const LinearProgressIndicator(minHeight: 2),
          if (connected)
            Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onKeyEvent: _handleKey,
              child: CommandBar(
                controller: _command,
                focusNode: _commandFocus,
                login: state.login,
                directory: state.directory,
                isRunning: state.isRunning,
                onSubmit: _submit,
                onStop: _viewModel.stop,
              ),
            ),
        ],
      ),
    );
  }
}
