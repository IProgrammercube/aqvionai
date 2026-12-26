import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/terminal/view_model/terminal_view_model.dart';

class TerminalScreen extends ConsumerStatefulWidget {
  const TerminalScreen({super.key});

  @override
  ConsumerState<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends ConsumerState<TerminalScreen> {
  final commandController = TextEditingController();
  final hostController = TextEditingController(text: "50.19.14.196");
  final userController = TextEditingController(text: "ec2-user");
  final commandFocus = FocusNode();
  final scrollController = ScrollController();

  final List<String> commandHistory = [];
  int historyIndex = 0;

  TerminalViewModel get viewModel =>
      ref.read(terminalViewModelProvider.notifier);

  @override
  void dispose() {
    commandController.dispose();
    hostController.dispose();
    userController.dispose();
    commandFocus.dispose();
    scrollController.dispose();
    super.dispose();
  }

  void submitCommand(String input) {
    final command = input.trim();
    if (command.isEmpty) return;
    commandHistory.add(command);
    historyIndex = commandHistory.length;
    commandController.clear();
    commandFocus.requestFocus();
    viewModel.execute(command);
  }

  /// Up and down arrows step through earlier commands.
  KeyEventResult handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (historyIndex > 0) showHistory(historyIndex - 1);
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (historyIndex < commandHistory.length) showHistory(historyIndex + 1);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void showHistory(int index) {
    historyIndex = index;
    final text = index < commandHistory.length ? commandHistory[index] : "";
    commandController.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.jumpTo(scrollController.position.maxScrollExtent);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(terminalViewModelProvider);
    ref.listen(terminalViewModelProvider.select((s) => s.lines),
        (_, _) => scrollToEnd());

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Aqvion Terminal"),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            tooltip: "Choose key file",
            onPressed: viewModel.pickKeyFile,
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow),
            tooltip: "Connect",
            onPressed: state.isConnecting
                ? null
                : () => viewModel.connect(
                    hostController.text.trim(), userController.text.trim()),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                TextField(
                  controller: hostController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Enter EC2 host",
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                ),
                TextField(
                  controller: userController,
                  style: const TextStyle(color: Colors.white),
                  decoration: const InputDecoration(
                    hintText: "Enter EC2 user (ec2-user/ubuntu)",
                    hintStyle: TextStyle(color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: state.lines.length,
              itemBuilder: (context, index) {
                return SelectableText(
                  state.lines[index],
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontFamily: "monospace",
                    fontSize: 15,
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                const Text(
                  "\$",
                  style: TextStyle(color: Colors.green, fontSize: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Focus(
                    canRequestFocus: false,
                    skipTraversal: true,
                    onKeyEvent: handleKey,
                    child: TextField(
                      controller: commandController,
                      focusNode: commandFocus,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: "Enter command",
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      onSubmitted: submitCommand,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
