import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:xterm/xterm.dart' hide TerminalState;

import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/terminal/view/terminal_theme.dart';
import 'package:aqvionai/features/terminal/view/terminal_widgets.dart';
import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';

/// The contents of one tab: a server's connection form and terminal.
class TerminalTabView extends ConsumerStatefulWidget {
  const TerminalTabView({
    super.key,
    required this.tabId,
    required this.isActive,
    this.server,
  });

  final int tabId;

  /// Whether this is the tab on screen. The others keep running behind it.
  final bool isActive;

  /// A saved server to connect to. Without one, the user enters the details.
  final SavedServer? server;

  @override
  ConsumerState<TerminalTabView> createState() => _TerminalTabViewState();
}

class _TerminalTabViewState extends ConsumerState<TerminalTabView> {
  late final _host = TextEditingController(text: widget.server?.host);
  late final _port =
      TextEditingController(text: '${widget.server?.port ?? 22}');
  late final _username =
      TextEditingController(text: widget.server?.username ?? 'ec2-user');
  final _form = GlobalKey<FormState>();
  final _terminalFocus = FocusNode();

  late final _provider = terminalViewModelProvider(widget.tabId);

  TerminalViewModel get _viewModel => ref.read(_provider.notifier);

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
  void didUpdateWidget(TerminalTabView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive && !oldWidget.isActive) _focusTerminal();
  }

  @override
  void dispose() {
    for (final controller in [_host, _port, _username]) {
      controller.dispose();
    }
    _terminalFocus.dispose();
    super.dispose();
  }

  void _focusTerminal() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.isActive) _terminalFocus.requestFocus();
    });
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
      builder: (_) => Theme(
        data: terminalTheme,
        child: ChangedIdentityDialog(
            host: _host.text.trim(), fingerprint: fingerprint),
      ),
    );
    if (trusted == true && mounted) _connect(trustedFingerprint: fingerprint);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text case final text? when mounted) {
      _viewModel.terminal.paste(text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.changedFingerprint),
        (_, fingerprint) {
      if (fingerprint != null) _askAboutChangedIdentity(fingerprint);
    });
    ref.listen(_provider.select((s) => s.status), (_, status) {
      if (status == ConnectionStatus.connected) _focusTerminal();
    });
    final connected = state.status == ConnectionStatus.connected;

    return ExcludeFocus(
      excluding: !widget.isActive,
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
                  isConnecting: state.status == ConnectionStatus.connecting,
                  onPickKey: _viewModel.pickKeyFile,
                  onConnect: _connect,
                ),
              ),
            if (state.notice case final notice?)
              ConnectionNoticeBar(notice: notice),
            Expanded(child: _panel(state, connected)),
          ],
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
            child: Stack(
              fit: StackFit.expand,
              children: [
                // Always present, so its size is known before connecting.
                TerminalView(
                  _viewModel.terminal,
                  focusNode: _terminalFocus,
                  theme: terminalColors,
                  textStyle: terminalTextStyle,
                  padding: const EdgeInsets.all(12),
                  readOnly: !connected,
                  deleteDetection: _isPhone,
                  shortcuts: _shortcuts,
                ),
                if (state.login.isEmpty)
                  const ColoredBox(
                      color: terminalPanel, child: TerminalEmptyMessage()),
              ],
            ),
          ),
          if (connected && _isPhone)
            TerminalKeyBar(
              ctrlArmed: state.ctrlArmed,
              onKey: _viewModel.terminal.keyInput,
              onCtrl: _viewModel.toggleCtrl,
              onPaste: _paste,
            ),
        ],
      ),
    );
  }
}

bool get _isPhone =>
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// Copy, paste and select all. Elsewhere than on Apple devices these need
/// Shift, because programs in the terminal use Ctrl with the same letters.
Map<ShortcutActivator, Intent> get _shortcuts {
  final isApple = defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;
  SingleActivator key(LogicalKeyboardKey letter) => SingleActivator(letter,
      meta: isApple, control: !isApple, shift: !isApple);
  return {
    key(LogicalKeyboardKey.keyC): CopySelectionTextIntent.copy,
    key(LogicalKeyboardKey.keyV):
        const PasteTextIntent(SelectionChangedCause.keyboard),
    key(LogicalKeyboardKey.keyA):
        const SelectAllTextIntent(SelectionChangedCause.keyboard),
  };
}
