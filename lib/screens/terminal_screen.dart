import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  String currentDir = "~"; // ✅ start in home directory

  final TextEditingController commandController = TextEditingController();
  final TextEditingController hostController =
  TextEditingController(text: "50.19.14.196");
  final TextEditingController userController =
  TextEditingController(text: "ec2-user");
  List<String> commandHistory = [];
  int historyIndex = 0;
  String? pemPath; // store selected PEM file path
  bool multiLineMode = true; // switch this with a button
  final List<String> terminalOutput = [
    "Aqvion AI Terminal",
    "Upload PEM file and connect..."
  ];

  SSHClient? client;

  /// 📂 Upload PEM file
  Future<void> pickPemFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pem'],
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        pemPath = result.files.single.path;
        terminalOutput.add("📂 PEM file selected: $pemPath");
      });
    } else {
      setState(() {
        terminalOutput.add("❌ No PEM file selected");
      });
    }
  }

  /// ▶️ Connect to EC2
  Future<void> connectToEC2() async {
    try {
      final host = hostController.text.trim();
      final user = userController.text.trim();

      if (host.isEmpty || user.isEmpty || pemPath == null) {
        setState(() {
          terminalOutput.add("❌ Missing host/user/pem file");
        });
        return;
      }

      final pemData = File(pemPath!).readAsStringSync();

      final socket = await SSHSocket.connect(host, 22);

      final identities = SSHKeyPair.fromPem(pemData); // this is already a List<SSHKeyPair>

      client = SSHClient(
        socket,
        username: user,
        identities: identities, // pass the list directly
      );

      setState(() {
        terminalOutput.add("✅ Connected to EC2 via dartssh2");
      });
    } catch (e) {
      setState(() {
        terminalOutput.add("❌ Connection failed: $e");
      });
    }
  }

  /// Run command and stream output
  // Add this at the top of your _TerminalScreenState class

  Future<void> executeCommand() async {
    final command = commandController.text.trim();
    if (command.isEmpty || client == null) return;

    setState(() {
      terminalOutput.add("\$ $command");
    });

    try {
      final cmd = command.trim();

      // ✅ Handle clear locally
      if (cmd == "clear") {
        setState(() {
          terminalOutput.clear();
          terminalOutput.add("[ec2-user@ip-10-0-1-211 $currentDir]");
        });
        return;
      }

      // ✅ Handle cd manually
      if (cmd.startsWith("cd")) {
        final parts = cmd.split(" ");
        if (parts.length > 1) {
          final target = parts[1];
          // Build full path relative to currentDir
          final session = await client!.execute("cd $currentDir && cd $target && pwd");
          final newDir = await utf8.decodeStream(session.stdout);
          if (newDir.isNotEmpty) {
            currentDir = newDir.trim();
          }
        }
        setState(() {
          terminalOutput.add("[ec2-user@ip-10-0-1-211 $currentDir]");
        });
        return;
      }

      // ✅ For all other commands, run inside currentDir
      final session = await client!.execute("cd $currentDir && $cmd");

      // Normal stdout
      session.stdout
          .map((bytes) => utf8.decode(bytes))
          .expand((chunk) => const LineSplitter().convert(chunk))
          .listen((line) {
        setState(() {
          terminalOutput.add(line);
        });
      });

      // Error output
      session.stderr
          .map((bytes) => utf8.decode(bytes))
          .expand((chunk) => const LineSplitter().convert(chunk))
          .listen((line) {
        setState(() {
          terminalOutput.add("❌ $line");
        });
      }, onDone: () {
        session.close();
        setState(() {
          terminalOutput.add("[ec2-user@ip-10-0-1-211 $currentDir]");
        });
      });
    } catch (e) {
      setState(() {
        terminalOutput.add("❌ Command failed: $e");
        terminalOutput.add("[ec2-user@ip-10-0-1-211 $currentDir]");
      });
    }

    commandController.clear();
  }


  @override
  void dispose() {
    client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Aqvion Terminal"),
        actions: [
          IconButton(
            icon: const Icon(Icons.upload_file),
            onPressed: pickPemFile, // 📂 upload PEM
          ),
          IconButton(
            icon: const Icon(Icons.play_arrow),
            onPressed: connectToEC2, // ▶️ connect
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
              padding: const EdgeInsets.all(16),
              itemCount: terminalOutput.length,
              itemBuilder: (context, index) {
                return SelectableText(
                  terminalOutput[index],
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
                  child: RawKeyboardListener(
                    focusNode: FocusNode(),
                    onKey: (event) {
                      if (event is RawKeyDownEvent) {
                        if (event.logicalKey == LogicalKeyboardKey.arrowUp) {
                          if (historyIndex > 0) {
                            historyIndex--;
                            commandController.text = commandHistory[historyIndex];
                            commandController.selection = TextSelection.fromPosition(
                              TextPosition(offset: commandController.text.length),
                            );
                          }
                        } else if (event.logicalKey == LogicalKeyboardKey.arrowDown) {
                          if (historyIndex < commandHistory.length - 1) {
                            historyIndex++;
                            commandController.text = commandHistory[historyIndex];
                            commandController.selection = TextSelection.fromPosition(
                              TextPosition(offset: commandController.text.length),
                            );
                          } else {
                            historyIndex = commandHistory.length;
                            commandController.clear();
                          }
                        }
                      }
                    },
                    child: TextField(
                      controller: commandController,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: "Enter command",
                        hintStyle: TextStyle(color: Colors.grey),
                        border: InputBorder.none,
                      ),
                      enableInteractiveSelection: true, // ✅ allows copy/paste
                      onSubmitted: (cmd) {
                        if (cmd.trim().isNotEmpty) {
                          commandHistory.add(cmd.trim());
                          historyIndex = commandHistory.length;
                          executeCommand();
                        }
                      },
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
