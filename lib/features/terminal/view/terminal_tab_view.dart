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
  final _selection = TerminalController();

  /// The text of the selection when the user made it.
  String? _selectedText;

  late final _provider = terminalViewModelProvider(widget.tabId);
  late final Terminal _terminal = _viewModel.terminal;

  TerminalViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    _selection.addListener(_rememberSelection);
    _terminal.addListener(_dropOldSelection);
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
    _terminal.removeListener(_dropOldSelection);
    _selection.dispose();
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
      _terminal.paste(text);
      _selection.clearSelection();
    }
  }

  String? _readSelection() => switch (_selection.selection) {
        final range? => _terminal.buffer.getText(range),
        null => null,
      };

  void _rememberSelection() => _selectedText = _readSelection();

  /// The selection belongs to places on the screen. Once they show something
  /// else, for example after `clear`, it would only be a coloured block.
  void _dropOldSelection() {
    if (_selectedText != null && _readSelection() != _selectedText) {
      _selection.clearSelection();
    }
  }

  bool get _hasSelection => _selectedText?.trim().isNotEmpty ?? false;

  void _selectAll() {
    final buffer = _terminal.buffer;
    _selection.setSelection(
      buffer.createAnchor(0, 0),
      buffer.createAnchor(_terminal.viewWidth, buffer.absoluteCursorY),
      mode: SelectionMode.line,
    );
  }

  void _do(_Command command) {
    switch (command) {
      case _Command.copy:
        // Never replaces what was copied before with nothing.
        if (_hasSelection) {
          Clipboard.setData(ClipboardData(text: _selectedText!));
        }
      case _Command.paste:
        if (ref.read(_provider).status == ConnectionStatus.connected) _paste();
      case _Command.selectAll:
        _selectAll();
      case _Command.clear:
        _viewModel.clear();
    }
  }

  Future<void> _showMenu(Offset position) async {
    final area =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final isConnected =
        ref.read(_provider).status == ConnectionStatus.connected;
    PopupMenuItem<_Command> item(
            _Command command, IconData icon, String label, String shortcut,
            {bool isEnabled = true}) =>
        PopupMenuItem(
          value: command,
          enabled: isEnabled,
          height: 40,
          child: Row(
            spacing: 12,
            children: [
              Icon(icon, size: 18),
              Expanded(child: Text(label)),
              Text(shortcut,
                  style: const TextStyle(color: terminalMuted, fontSize: 12)),
            ],
          ),
        );
    final keys = _isApple ? '⌘' : 'Ctrl+Shift+';
    final command = await showMenu<_Command>(
      context: context,
      color: terminalSurface,
      constraints: const BoxConstraints(minWidth: 230),
      position: RelativeRect.fromRect(
          area.globalToLocal(position) & Size.zero, Offset.zero & area.size),
      items: [
        item(_Command.copy, Icons.copy_rounded, 'Copy', '${keys}C',
            isEnabled: _hasSelection),
        item(_Command.paste, Icons.paste_rounded, 'Paste', '${keys}V',
            isEnabled: isConnected),
        item(_Command.selectAll, Icons.select_all_rounded, 'Select all',
            '${keys}A'),
        const PopupMenuDivider(),
        item(_Command.clear, Icons.cleaning_services_outlined, 'Clear output',
            ''),
      ],
    );
    if (!mounted) return;
    if (command != null) _do(command);
    _focusTerminal();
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
                Actions(
                  actions: {
                    _CommandIntent: CallbackAction<_CommandIntent>(
                        onInvoke: (intent) => _do(intent.command)),
                  },
                  child: TerminalView(
                    _terminal,
                    controller: _selection,
                    focusNode: _terminalFocus,
                    // The first click only removes a selection.
                    onTapUp: (_, _) => _terminalFocus.requestFocus(),
                    onSecondaryTapUp: (details, _) =>
                        _showMenu(details.globalPosition),
                    theme: terminalColors,
                    textStyle: terminalTextStyle,
                    padding: const EdgeInsets.all(12),
                    readOnly: !connected,
                    deleteDetection: _isPhone,
                    shortcuts: _shortcuts,
                  ),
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
              onKey: _terminal.keyInput,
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

bool get _isApple =>
    defaultTargetPlatform == TargetPlatform.macOS ||
    defaultTargetPlatform == TargetPlatform.iOS;

/// What the menu and the keyboard can do in the terminal.
enum _Command { copy, paste, selectAll, clear }

class _CommandIntent extends Intent {
  const _CommandIntent(this.command);

  final _Command command;
}

/// Copy, paste and select all. Elsewhere than on Apple devices these need
/// Shift, because programs in the terminal use Ctrl with the same letters.
Map<ShortcutActivator, Intent> get _shortcuts {
  SingleActivator key(LogicalKeyboardKey letter) => SingleActivator(letter,
      meta: _isApple, control: !_isApple, shift: !_isApple);
  return {
    key(LogicalKeyboardKey.keyC): const _CommandIntent(_Command.copy),
    key(LogicalKeyboardKey.keyV): const _CommandIntent(_Command.paste),
    key(LogicalKeyboardKey.keyA): const _CommandIntent(_Command.selectAll),
  };
}
