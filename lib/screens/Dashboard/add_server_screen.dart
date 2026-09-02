import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'dart:io';
import 'dart:convert';
import 'package:dartssh2/dartssh2.dart';

class AddServerScreen extends StatefulWidget {
  const AddServerScreen({super.key});

  @override
  State<AddServerScreen> createState() => _AddServerScreenState();
}

class _AddServerScreenState extends State<AddServerScreen> {
  final _formKey = GlobalKey<FormState>();
  int _currentStep = 0;

  // Controllers
  final _labelController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: "22");
  final _groupController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  final _sshKeyController = TextEditingController();
  final _userController = TextEditingController(text: "ec2-user");

  bool testConnection = false;
  String connectionStatus = "";

  SSHClient? client;

  /// Browse SSH key file
  Future<void> pickSSHKey() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pem', 'key'],
    );
    if (result != null && result.files.single.path != null) {
      setState(() {
        _sshKeyController.text = result.files.single.path!;
      });
    }
  }

  /// Test connection using dartssh2 (actually runs a command)
  Future<void> runTestConnection() async {
    try {
      final host = _hostController.text.trim();
      final user = _userController.text.trim();
      final pemPath = _sshKeyController.text.trim();

      if (host.isEmpty || user.isEmpty || pemPath.isEmpty) {
        setState(() => connectionStatus = "❌ Missing host/user/SSH key");
        return;
      }

      final pemData = File(pemPath).readAsStringSync();
      final socket = await SSHSocket.connect(host, int.parse(_portController.text));
      final identities = SSHKeyPair.fromPem(pemData);

      client = SSHClient(socket, username: user, identities: identities);

      // ✅ Actually test authentication by running a simple command
      final session = await client!.execute("echo hello");
      final output = await utf8.decodeStream(session.stdout);
      session.close();

      if (output.trim() == "hello") {
        setState(() => connectionStatus = "✅ Test connection successful");
      } else {
        setState(() => connectionStatus = "❌ Authentication failed");
      }
    } catch (e) {
      setState(() => connectionStatus = "❌ Connection failed: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1F2937),
      appBar: AppBar(
        backgroundColor: const Color(0xFF111827),
        title: const Text("Add New Server"),
      ),
      body: Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.dark(primary: Color(0xFF4F46E5)),
          canvasColor: const Color(0xFF1F2937),
        ),
        child: Stepper(
          type: StepperType.horizontal,
          currentStep: _currentStep,
          onStepTapped: (step) => setState(() => _currentStep = step),
          onStepContinue: () {
            if (_currentStep < 2) {
              setState(() => _currentStep += 1);
            } else {
              if (_formKey.currentState!.validate()) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Server added successfully")),
                );
                Navigator.pop(context);
              }
            }
          },
          onStepCancel: () {
            if (_currentStep > 0) {
              setState(() => _currentStep -= 1);
            } else {
              Navigator.pop(context);
            }
          },
          steps: [
            // Step 1: Server Details
            Step(
              title: const Text("Server Details"),
              content: Form(
                key: _formKey,
                child: Column(
                  children: [
                    _styledField(_labelController, "Server Name *", "e.g. Production Server"),
                    const SizedBox(height: 16),
                    _styledField(_hostController, "Host / IP Address *", "e.g. 192.168.1.100"),
                    const SizedBox(height: 16),
                    _styledField(_portController, "Port", "Default: 22", number: true),
                    const SizedBox(height: 16),
                    _styledField(_groupController, "Server Group (Optional)", "Select or create a group"),
                    const SizedBox(height: 16),
                    _styledField(_descriptionController, "Description (Optional)", "Add a description...", multiLine: true),
                    const SizedBox(height: 16),
                    _styledField(_tagsController, "Tags (Optional)", "Add tags and press Enter..."),
                  ],
                ),
              ),
            ),

            // Step 2: Authentication
            Step(
              title: const Text("Authentication"),
              content: Column(
                children: [
                  _styledField(_userController, "User *", "e.g. ec2-user"),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: _sshKeyController,
                          readOnly: true,
                          style: const TextStyle(color: Colors.white),
                          decoration: const InputDecoration(
                            labelText: "SSH Key Path",
                            hintText: "Browse your private key file",
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.folder_open),
                        label: const Text("Browse"),
                        onPressed: pickSSHKey,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SwitchListTile(
                    value: testConnection,
                    onChanged: (val) async {
                      setState(() => testConnection = val);
                      if (val) {
                        await runTestConnection();
                      } else {
                        setState(() => connectionStatus = "");
                      }
                    },
                    title: const Text("Test Connection", style: TextStyle(color: Colors.white)),
                    subtitle: Text(
                      connectionStatus.isEmpty
                          ? "Test the connection before saving"
                          : connectionStatus,
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ),
                ],
              ),
            ),

            // Step 3: Advanced
            Step(
              title: const Text("Advanced"),
              content: const Text(
                "Advanced settings can be configured here later.",
                style: TextStyle(color: Colors.white70),
              ),
            ),
          ],
          controlsBuilder: (context, details) {
            return Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Colors.white24),
                  ),
                  onPressed: details.onStepCancel,
                  child: const Text("Cancel"),
                ),
                const SizedBox(width: 12),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4F46E5),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: details.onStepContinue,
                  child: Text(
                    _currentStep == 2 ? "Finish" : "Next →",
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _styledField(TextEditingController controller, String label, String hint,
      {bool number = false, bool multiLine = false}) {
    return TextFormField(
      controller: controller,
      keyboardType: number ? TextInputType.number : TextInputType.text,
      maxLines: multiLine ? 3 : 1,
      style: const TextStyle(color: Colors.white),
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        labelStyle: const TextStyle(color: Colors.white70),
        hintStyle: const TextStyle(color: Colors.white38),
        filled: true,
        fillColor: const Color(0xFF374151),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      validator: (v) {
        if (label.contains("*") && (v == null || v.isEmpty)) {
          return "Required field";
        }
        return null;
      },
    );
  }
}
