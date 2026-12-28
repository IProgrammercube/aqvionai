import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/activity/view/activity_theme.dart';
import 'package:aqvionai/features/files/view/file_table.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/services/model/server_service.dart';
import 'package:aqvionai/features/services/view_model/log_view_model.dart';

/// Follows the log of a service, or of the whole server.
class LogScreen extends ConsumerStatefulWidget {
  const LogScreen({super.key, required this.id, required this.serverName});

  final LogId id;
  final String serverName;

  @override
  ConsumerState<LogScreen> createState() => _LogScreenState();
}

class _LogScreenState extends ConsumerState<LogScreen> {
  late final _provider = logViewModelProvider(widget.id);
  final _search = TextEditingController();
  final _scroll = ScrollController();
  bool _onlyErrors = false;

  /// What is shown while the user reads older lines, so that new ones don't
  /// push them away. Null while the newest are shown.
  List<LogLine>? _held;

  LogViewModel get _viewModel => ref.read(_provider.notifier);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final isAtNewest = _scroll.offset < 30;
      if (isAtNewest == (_held == null)) return;
      setState(() => _held = isAtNewest ? null : ref.read(_provider).lines);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.open();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _showNewest() {
    setState(() => _held = null);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  List<LogLine> _found(List<LogLine> lines) {
    final text = _search.text.trim().toLowerCase();
    return [
      for (final line in lines)
        if ((!_onlyErrors || line.level == LogLevel.error) &&
            (text.isEmpty ||
                line.text.toLowerCase().contains(text) ||
                (line.source?.toLowerCase().contains(text) ?? false)))
          line,
    ];
  }

  Future<void> _download(LogPeriod period) async {
    try {
      final name = await _viewModel.download(period);
      if (name == null || !mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('$name was saved.')));
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    }
  }

  Future<void> _copy(List<LogLine> lines) async {
    await Clipboard.setData(ClipboardData(
        text: [
      for (final line in lines)
        [
          if (line.time case final time?) _formatTime(time),
          if (line.source case final source?) '$source:',
          line.text,
        ].join(' '),
    ].join('\n')));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            'Copied ${lines.length} ${lines.length == 1 ? 'line' : 'lines'}.')));
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final lines = _found(_held ?? state.lines);
    return Theme(
      data: filesTheme,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
              '${widget.id.service ?? 'Server'} log · ${widget.serverName}'),
          actions: [
            if (state.isLive)
              const Padding(
                padding: EdgeInsets.only(right: 16),
                child: Row(
                  spacing: 6,
                  children: [
                    Icon(Icons.circle, size: 9, color: Color(0xFF15803D)),
                    Text('Live',
                        style: TextStyle(
                            color: Color(0xFF15803D),
                            fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                _tools(state, lines),
                if (state.problem case final problem?)
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: ConnectionNoticeBar(
                            notice: (text: problem, isError: false)),
                      ),
                      FilledButton(
                          onPressed: _viewModel.reopen,
                          child: const Text('Try again')),
                    ],
                  ),
                Expanded(child: _panel(state, lines)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tools(LogState state, List<LogLine> lines) => Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 230,
            height: 40,
            child: TextField(
              controller: _search,
              autocorrect: false,
              style: const TextStyle(fontSize: 14),
              decoration: const InputDecoration(
                hintText: 'Search this log',
                prefixIcon: Icon(Icons.search_rounded, size: 19),
                contentPadding: EdgeInsets.zero,
              ),
              onChanged: (_) => setState(() {}),
            ),
          ),
          FilterChip(
            label: const Text('Errors only'),
            selected: _onlyErrors,
            backgroundColor: Colors.white,
            selectedColor: const Color(0xFFFEE2E2),
            side: const BorderSide(color: filesBorder),
            onSelected: (value) => setState(() => _onlyErrors = value),
          ),
          if (state.files.isNotEmpty)
            PopupMenuButton<String>(
              tooltip: 'Choose a log',
              color: Colors.white,
              // An empty name stands for the server's own log.
              initialValue: state.file ?? '',
              onSelected: (file) {
                _showNewest();
                _viewModel.showFile(file.isEmpty ? null : file);
              },
              itemBuilder: (_) => [
                const PopupMenuItem(value: '', child: Text('Service log')),
                for (final file in state.files)
                  PopupMenuItem(value: file, child: Text(file)),
              ],
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(state.file?.split('/').last ?? 'Service log'),
                    const Icon(Icons.arrow_drop_down_rounded),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 17),
            label: const Text('Copy'),
            onPressed: lines.isEmpty ? null : () => _copy(lines),
          ),
          if (state.isDownloading)
            OutlinedButton.icon(
              icon: const SizedBox.square(
                  dimension: 15,
                  child: CircularProgressIndicator(strokeWidth: 2)),
              label: const Text('Cancel download'),
              onPressed: _viewModel.cancelDownload,
            )
          else if (state.file != null)
            OutlinedButton.icon(
              icon: const Icon(Icons.download_rounded, size: 19),
              label: const Text('Download'),
              onPressed: () => _download(LogPeriod.all),
            )
          else
            MenuAnchor(
              style: const MenuStyle(
                  backgroundColor: WidgetStatePropertyAll(Colors.white)),
              menuChildren: [
                for (final period in LogPeriod.values)
                  MenuItemButton(
                      onPressed: () => _download(period),
                      child: Text(period.label)),
              ],
              builder: (_, menu, _) => OutlinedButton.icon(
                icon: const Icon(Icons.download_rounded, size: 19),
                label: const Text('Download'),
                onPressed: () => menu.isOpen ? menu.close() : menu.open(),
              ),
            ),
        ],
      );

  Widget _panel(LogState state, List<LogLine> lines) {
    if (lines.isEmpty) {
      return Container(
        decoration: filesCard,
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: Text(
          state.lines.isNotEmpty
              ? 'Nothing found in the lines shown.'
              : state.isLive
                  ? 'No entries yet. New ones appear here.'
                  : state.problem == null
                      ? 'Opening the log...'
                      : 'Nothing to show.',
          style: const TextStyle(color: activityMuted),
        ),
      );
    }
    return Container(
      decoration: filesCard,
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          SelectionArea(
            child: LayoutBuilder(
              builder: (_, constraints) => ListView.builder(
                controller: _scroll,
                // Keeps the newest line in view.
                reverse: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: lines.length,
                itemBuilder: (_, i) => _line(lines[lines.length - 1 - i],
                    isWide: constraints.maxWidth >= 700),
              ),
            ),
          ),
          if (_held != null)
            Positioned(
              right: 16,
              bottom: 16,
              child: FilledButton.icon(
                icon: const Icon(Icons.arrow_downward_rounded, size: 17),
                label: const Text('Newest'),
                onPressed: _showNewest,
              ),
            ),
        ],
      ),
    );
  }

  Widget _line(LogLine line, {required bool isWide}) {
    final color = switch (line.level) {
      LogLevel.error => filesRed,
      LogLevel.warning => const Color(0xFF92400E),
      LogLevel.normal => null,
    };
    final muted = filesMono.copyWith(fontSize: 12.5, color: activityMuted);
    final time = line.time;
    final about = [
      if (time != null) _formatTime(time),
      ?line.source,
    ].join('  ');
    final text =
        Text(line.text, style: filesMono.copyWith(fontSize: 12.5, color: color));
    return Container(
      color: line.level == LogLevel.error ? const Color(0xFFFEF2F2) : null,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      child: about.isEmpty
          ? text
          : isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 14,
                  children: [
                    SizedBox(
                        width: 270,
                        child: Text(about,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: muted)),
                    Expanded(child: text),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [Text(about, style: muted), text],
                ),
    );
  }

  /// In the time zone of this device, with the day if it is not today.
  static String _formatTime(DateTime time) {
    String two(int value) => '$value'.padLeft(2, '0');
    final clock = '${two(time.hour)}:${two(time.minute)}:${two(time.second)}';
    return DateUtils.isSameDay(time, DateTime.now())
        ? clock
        : '${formatDate(time)} $clock';
  }
}
