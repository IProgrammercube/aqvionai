import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/docker/view_model/container_log_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';

/// Follows what a container writes.
class ContainerLogScreen extends ConsumerStatefulWidget {
  const ContainerLogScreen({super.key, required this.id, required this.name});

  final ContainerLogId id;
  final String name;

  @override
  ConsumerState<ContainerLogScreen> createState() =>
      _ContainerLogScreenState();
}

class _ContainerLogScreenState extends ConsumerState<ContainerLogScreen> {
  late final _provider = containerLogViewModelProvider(widget.id);
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(_provider.notifier).open();
    });
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final text = _search.text.trim().toLowerCase();
    return Theme(
      data: filesTheme,
      child: Scaffold(
        appBar: AppBar(title: Text('${widget.name} log')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Wrap(
                  spacing: 12,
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
                    if (state.isLive)
                      const Text('Live',
                          style: TextStyle(
                              color: Color(0xFF15803D),
                              fontWeight: FontWeight.w600))
                    else
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh_rounded, size: 19),
                        label: const Text('Read again'),
                        onPressed: ref.read(_provider.notifier).open,
                      ),
                  ],
                ),
                if (state.problem case final problem?)
                  ConnectionNoticeBar(notice: (text: problem, isError: true)),
                Expanded(
                  child: ServerOutput(
                    height: null,
                    emptyText: state.lines.isEmpty
                        ? 'Nothing written yet.'
                        : 'Nothing found.',
                    lines: text.isEmpty
                        ? state.lines
                        : [
                            for (final line in state.lines)
                              if (line.toLowerCase().contains(text)) line,
                          ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
