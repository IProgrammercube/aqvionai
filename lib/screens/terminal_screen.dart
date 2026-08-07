import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:dartssh2/dartssh2.dart';
import 'package:file_picker/file_picker.dart';

class TerminalScreen extends StatefulWidget {
  const TerminalScreen({super.key});

  @override
  State<TerminalScreen> createState() => _TerminalScreenState();
}

class _TerminalScreenState extends State<TerminalScreen> {
  final TextEditingController commandController = TextEditingController();
  final TextEditingController hostController =
  TextEditingController(text: "50.19.14.196");
  final TextEditingController userController =
  TextEditingController(text: "ec2-user");

  String? pemPath; // store selected PEM file path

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
  Future<void> executeCommand() async {
    final command = commandController.text.trim();
    if (command.isEmpty || client == null) return;

    setState(() {
      terminalOutput.add("\$ $command");
    });

    try {
      final cmd = command.trim();

      if (cmd == "clear") {
        setState(() {
          terminalOutput.clear();
          // ✅ Show prompt again after clear
          terminalOutput.add("[ec2-user@ip-10-0-1-211 ~]");
        });
        return;
      }

      final session = await client!.execute(cmd);

      // ✅ Normal stdout handling
      session.stdout
          .map((bytes) => utf8.decode(bytes))
          .expand((chunk) => const LineSplitter().convert(chunk))
          .listen((line) {
        setState(() {
          terminalOutput.add(line);
        });
      });

      // ✅ Error output handling
      session.stderr
          .map((bytes) => utf8.decode(bytes))
          .expand((chunk) => const LineSplitter().convert(chunk))
          .listen((line) {
        setState(() {
          terminalOutput.add("❌ $line");
        });
      }, onDone: () {
        session.close();
        // ✅ After command finishes, show prompt again
        setState(() {
          terminalOutput.add("[ec2-user@ip-10-0-1-211 ~]");
        });
      });
    } catch (e) {
      setState(() {
        terminalOutput.add("❌ Command failed: $e");
        terminalOutput.add("[ec2-user@ip-10-0-1-211 ~] ");
      });
    }



    catch (e) {
      setState(() {
        terminalOutput.add("❌ Command failed: $e");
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
                return Text(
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
                  child: TextField(
                    controller: commandController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: "Enter command",
                      hintStyle: TextStyle(color: Colors.grey),
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => executeCommand(),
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
