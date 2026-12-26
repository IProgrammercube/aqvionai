import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/add_server_view_model.dart';

class AddServerScreen extends ConsumerStatefulWidget {
  const AddServerScreen({super.key});

  @override
  ConsumerState<AddServerScreen> createState() => _AddServerScreenState();
}

class _AddServerScreenState extends ConsumerState<AddServerScreen> {
  final _formKey = GlobalKey<FormState>();
  final _authFormKey = GlobalKey<FormState>();

  // Controllers
  final _labelController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: "22");
  final _groupController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  final _sshKeyController = TextEditingController();
  final _userController = TextEditingController(text: "ec2-user");

  AddServerViewModel get _viewModel =>
      ref.read(addServerViewModelProvider.notifier);

  @override
  void dispose() {
    for (final controller in [
      _labelController,
      _hostController,
      _portController,
      _groupController,
      _descriptionController,
      _tagsController,
      _sshKeyController,
      _userController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Browse SSH key file
  Future<void> pickSSHKey() async {
    final path = await _viewModel.pickKeyFile();
    if (path != null && mounted) _sshKeyController.text = path;
  }

  Future<void> saveServer() async {
    if (!_formKey.currentState!.validate()) {
      _viewModel.goToStep(AddServerViewModel.detailsStep);
      return;
    }
    if (!_authFormKey.currentState!.validate()) {
      _viewModel.goToStep(AddServerViewModel.authenticationStep);
      return;
    }
    final saved = await _viewModel.save(
      SavedServer(
        name: _labelController.text.trim(),
        host: _hostController.text.trim(),
        port: int.parse(_portController.text.trim()),
        username: _userController.text.trim(),
        group: _groupController.text.trim(),
        description: _descriptionController.text.trim(),
        tags: _tagsController.text
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toList(),
      ),
    );
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text("Server added successfully")));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addServerViewModelProvider);
    ref.listen(addServerViewModelProvider.select((state) => state.error), (
      _,
      error,
    ) {
      if (error != null) showErrorMessage(context, error);
    });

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
          currentStep: state.step,
          onStepTapped: _viewModel.goToStep,
          onStepContinue: () {
            if (state.step < AddServerViewModel.lastStep) {
              _viewModel.goToStep(state.step + 1);
            } else {
              saveServer();
            }
          },
          onStepCancel: () {
            if (state.step > 0) {
              _viewModel.goToStep(state.step - 1);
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
                    _styledField(
                      _labelController,
                      "Server Name *",
                      "e.g. Production Server",
                    ),
                    const SizedBox(height: 16),
                    _styledField(
                      _hostController,
                      "Host / IP Address *",
                      "e.g. 192.168.1.100",
                    ),
                    const SizedBox(height: 16),
                    _styledField(
                      _portController,
                      "Port",
                      "Default: 22",
                      number: true,
                    ),
                    const SizedBox(height: 16),
                    _styledField(
                      _groupController,
                      "Server Group (Optional)",
                      "Select or create a group",
                    ),
                    const SizedBox(height: 16),
                    _styledField(
                      _descriptionController,
                      "Description (Optional)",
                      "Add a description...",
                      multiLine: true,
                    ),
                    const SizedBox(height: 16),
                    _styledField(
                      _tagsController,
                      "Tags (Optional)",
                      "Separate tags with commas",
                    ),
                  ],
                ),
              ),
            ),

            // Step 2: Authentication
            Step(
              title: const Text("Authentication"),
              content: Form(
                key: _authFormKey,
                child: Column(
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
                      value: state.testConnection,
                      onChanged: (enabled) => _viewModel.setTestConnection(
                        enabled,
                        host: _hostController.text.trim(),
                        port: _portController.text.trim(),
                        username: _userController.text.trim(),
                        keyPath: _sshKeyController.text.trim(),
                      ),
                      title: const Text(
                        "Test Connection",
                        style: TextStyle(color: Colors.white),
                      ),
                      subtitle: Text(
                        state.connectionStatus.isEmpty
                            ? "Test the connection before saving"
                            : state.connectionStatus,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                  ],
                ),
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
                  onPressed: state.isSaving ? null : details.onStepContinue,
                  child: Text(
                    state.isSaving
                        ? "Saving..."
                        : state.step == AddServerViewModel.lastStep
                        ? "Finish"
                        : "Next →",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _styledField(
    TextEditingController controller,
    String label,
    String hint, {
    bool number = false,
    bool multiLine = false,
  }) {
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
        if (label.contains("*") && (v == null || v.trim().isEmpty)) {
          return "Required field";
        }
        if (number) {
          final port = int.tryParse((v ?? "").trim());
          if (port == null || port < 1 || port > 65535) {
            return "Enter a port from 1 to 65535";
          }
        }
        return null;
      },
    );
  }
}
