import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/add_server_view_model.dart';

const _cloudProviders = [
  "AWS",
  "Microsoft Azure",
  "Google Cloud",
  "DigitalOcean",
  "Other",
];

class AddServerScreen extends ConsumerStatefulWidget {
  const AddServerScreen({super.key});

  @override
  ConsumerState<AddServerScreen> createState() => _AddServerScreenState();
}

class _AddServerScreenState extends ConsumerState<AddServerScreen> {
  // One form per step.
  final _formKeys = List.generate(3, (_) => GlobalKey<FormState>());

  final _nameController = TextEditingController();
  final _hostController = TextEditingController();
  final _portController = TextEditingController(text: "22");
  final _groupController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _tagsController = TextEditingController();
  final _regionController = TextEditingController();
  final _instanceIdController = TextEditingController();
  final _userController = TextEditingController(text: "ec2-user");

  String? _cloudProvider;
  String? _keyPath;

  AddServerViewModel get _viewModel =>
      ref.read(addServerViewModelProvider.notifier);

  @override
  void initState() {
    super.initState();
    for (final controller in [
      _hostController,
      _portController,
      _userController,
    ]) {
      controller.addListener(_connectionDetailsChanged);
    }
  }

  void _connectionDetailsChanged() {
    if (ref.read(addServerViewModelProvider).connectionTest != null) {
      _viewModel.clearConnectionTest();
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _nameController,
      _hostController,
      _portController,
      _groupController,
      _descriptionController,
      _tagsController,
      _regionController,
      _instanceIdController,
      _userController,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickKey() async {
    final path = await _viewModel.pickKeyFile();
    if (path != null && mounted) _setKey(path);
  }

  void _setKey(String? path) {
    setState(() => _keyPath = path);
    _viewModel.clearConnectionTest();
  }

  Future<void> _save() async {
    for (final (step, form) in _formKeys.indexed) {
      if (!form.currentState!.validate()) {
        _viewModel.goToStep(step);
        return;
      }
    }
    final saved = await _viewModel.save(
      SavedServer(
        name: _nameController.text.trim(),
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
        cloudProvider: _cloudProvider,
        cloudRegion: _regionController.text.trim(),
        cloudInstanceId: _instanceIdController.text.trim(),
      ),
      keyPath: _keyPath,
    );
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Server added successfully")));
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(addServerViewModelProvider);
    ref.listen(addServerViewModelProvider.select((state) => state.error),
        (_, error) {
      if (error != null) showErrorMessage(context, error);
    });

    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text("Add Server")),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Stepper(
              type: StepperType.horizontal,
              elevation: 0,
              currentStep: state.step,
              onStepTapped: _viewModel.goToStep,
              onStepContinue: () => state.step < AddServerViewModel.lastStep
                  ? _viewModel.goToStep(state.step + 1)
                  : _save(),
              onStepCancel: () => state.step > 0
                  ? _viewModel.goToStep(state.step - 1)
                  : Navigator.pop(context),
              steps: [
                _step(AddServerViewModel.detailsStep, state, "Server",
                    _detailsFields()),
                _step(AddServerViewModel.cloudStep, state, "Cloud",
                    _cloudFields()),
                _step(AddServerViewModel.keyStep, state, "SSH key",
                    _keyFields(state)),
              ],
              controlsBuilder: (_, details) => _controls(state, details),
            ),
          ),
        ),
      ),
    );
  }

  Step _step(int index, AddServerState state, String title,
      List<Widget> fields) {
    return Step(
      // Phones have room for the current step's title only.
      title: MediaQuery.sizeOf(context).width < 500 && state.step != index
          ? Semantics(label: title)
          : Text(title),
      isActive: state.step >= index,
      state: state.step > index ? StepState.complete : StepState.indexed,
      content: Form(
        key: _formKeys[index],
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 16,
          // Leaves room for the first field's floating label.
          children: [const SizedBox.shrink(), ...fields],
        ),
      ),
    );
  }

  List<Widget> _detailsFields() => [
        _field(_nameController, "Server Name *", "e.g. Production Server"),
        _field(_hostController, "Host / IP Address *", "e.g. 192.168.1.100"),
        _field(_portController, "Port", "Default: 22", number: true),
        _field(_groupController, "Server Group (Optional)", "e.g. Web servers"),
        _field(_descriptionController, "Description (Optional)",
            "What is this server for?",
            lines: 3),
        _field(_tagsController, "Tags (Optional)", "Separate tags with commas"),
      ];

  List<Widget> _cloudFields() => [
        const _Hint("Where this server is hosted. Leave empty if it is not "
            "in the cloud."),
        DropdownButtonFormField<String?>(
          initialValue: _cloudProvider,
          isExpanded: true,
          decoration:
              const InputDecoration(labelText: "Cloud Provider (Optional)"),
          items: [
            const DropdownMenuItem(child: Text("None")),
            for (final provider in _cloudProviders)
              DropdownMenuItem(value: provider, child: Text(provider)),
          ],
          onChanged: (provider) => _cloudProvider = provider,
        ),
        _field(_regionController, "Region (Optional)", "e.g. ap-south-1"),
        _field(_instanceIdController, "Instance ID (Optional)",
            "e.g. i-0abc123def456"),
      ];

  List<Widget> _keyFields(AddServerState state) => [
        _field(_userController, "SSH Username *", "e.g. ec2-user or ubuntu"),
        _KeyPicker(
          fileName: _keyPath?.split(RegExp(r'[/\\]')).last,
          onPick: _pickKey,
          onClear: () => _setKey(null),
        ),
        const _Hint("The key is encrypted before it is stored in the database, "
            "and is never shown again."),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: state.isTesting
                ? null
                : () => _viewModel.testConnection(
                      host: _hostController.text.trim(),
                      port: _portController.text.trim(),
                      username: _userController.text.trim(),
                      keyPath: _keyPath,
                    ),
            icon: const Icon(Icons.wifi_tethering, size: 18),
            label: Text(state.isTesting ? "Testing..." : "Test connection"),
          ),
        ),
        if (state.connectionTest case final result?)
          _TestResult(succeeded: result.succeeded, message: result.message),
      ];

  Widget _controls(AddServerState state, ControlsDetails details) {
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 12,
        runSpacing: 8,
        children: [
          OutlinedButton(
            onPressed: state.isSaving ? null : details.onStepCancel,
            child: Text(state.step == 0 ? "Cancel" : "Back"),
          ),
          FilledButton(
            onPressed: state.isSaving ? null : details.onStepContinue,
            child: Text(
              state.isSaving
                  ? "Saving..."
                  : state.step == AddServerViewModel.lastStep
                      ? "Save server"
                      : "Next",
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    bool number = false,
    int lines = 1,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: number ? TextInputType.number : null,
      maxLines: lines,
      decoration: InputDecoration(labelText: label, hintText: hint),
      validator: (value) {
        final text = (value ?? "").trim();
        if (label.endsWith("*") && text.isEmpty) return "Required field";
        if (number) {
          final port = int.tryParse(text);
          if (port == null || port < 1 || port > 65535) {
            return "Enter a port from 1 to 65535";
          }
        }
        return null;
      },
    );
  }
}

class _Hint extends StatelessWidget {
  const _Hint(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        style: const TextStyle(
            color: serversMutedText, fontSize: 13, height: 1.4),
      );
}

class _KeyPicker extends StatelessWidget {
  const _KeyPicker({
    required this.fileName,
    required this.onPick,
    required this.onClear,
  });

  final String? fileName;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final name = fileName;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
            color: name == null ? const Color(0xFFCBD0DA) : serversPrimary),
      ),
      child: Row(
        children: [
          const Icon(Icons.key_rounded, color: Color(0xFFCA8A04)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name ?? "SSH private key",
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  name == null
                      ? "Choose a .pem or .key file"
                      : "Ready to save",
                  style: const TextStyle(
                      color: serversMutedText, fontSize: 13),
                ),
              ],
            ),
          ),
          if (name != null)
            IconButton(
              tooltip: "Remove key",
              onPressed: onClear,
              icon: const Icon(Icons.close, size: 20),
            ),
          TextButton(
            onPressed: onPick,
            child: Text(name == null ? "Browse" : "Change"),
          ),
        ],
      ),
    );
  }
}

class _TestResult extends StatelessWidget {
  const _TestResult({required this.succeeded, required this.message});

  final bool succeeded;
  final String message;

  @override
  Widget build(BuildContext context) {
    final color =
        succeeded ? const Color(0xFF15803D) : const Color(0xFFB91C1C);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(succeeded ? Icons.check_circle : Icons.error_outline,
            size: 20, color: color),
        const SizedBox(width: 8),
        Expanded(child: Text(message, style: TextStyle(color: color))),
      ],
    );
  }
}
