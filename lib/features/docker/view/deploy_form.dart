import 'package:flutter/material.dart';

import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Asks what to run. [onDeploy] returns whether the server has started.
class DeployForm extends StatefulWidget {
  const DeployForm(
      {super.key, required this.isEnabled, required this.onDeploy});

  final bool isEnabled;
  final Future<bool> Function(Deployment deployment) onDeploy;

  @override
  State<DeployForm> createState() => _DeployFormState();
}

class _DeployFormState extends State<DeployForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _image = TextEditingController();
  final _version = TextEditingController(text: 'latest');
  final _port = TextEditingController();
  final _containerPort = TextEditingController(text: '80');
  final _settings = TextEditingController();
  final _dataFolder = TextEditingController();
  bool _isPublic = true;
  bool _showsMore = false;
  bool _isStarting = false;

  @override
  void dispose() {
    for (final controller in [
      _name, _image, _version, _port, _containerPort, _settings, _dataFolder, //
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    String text(TextEditingController controller) => controller.text.trim();
    _image.text = cleanImage(_image.text);
    setState(() => _isStarting = true);
    final started = await widget.onDeploy(Deployment(
      name: text(_name),
      image: _image.text,
      version: text(_version),
      settings: settingLines(_settings.text),
      publishing: (
        port: int.parse(text(_port)),
        containerPort: int.parse(text(_containerPort)),
        isPublic: _isPublic,
        dataFolder: text(_dataFolder).isEmpty ? null : text(_dataFolder),
      ),
    ));
    if (!mounted) return;
    setState(() => _isStarting = false);
    // They can hold passwords, so they don't stay on the screen. The rest does,
    // for another try.
    if (started) _settings.clear();
  }

  Widget _field(String label, TextEditingController controller,
          String? Function(String value) check,
          {String? hint, String? help, bool isNumber = false}) =>
      TextFormField(
        controller: controller,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: isNumber ? TextInputType.number : null,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: help,
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
        validator: (value) => check(value!.trim()),
      );

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            const Text('Deploy', style: installerTitle),
            _field('Name', _name, containerNameProblem, hint: 'shop'),
            _field('Image', _image, imageProblem,
                hint: 'quay.io/my-company/shop'),
            _field('Version', _version, versionProblem, hint: '1.0'),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                    child: _field('Server port', _port, portProblem,
                        hint: '8081', isNumber: true)),
                Expanded(
                    child: _field(
                        'Container port', _containerPort, portProblem,
                        isNumber: true)),
              ],
            ),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: Icon(_showsMore
                    ? Icons.expand_less_rounded
                    : Icons.expand_more_rounded),
                label: const Text('More options'),
                onPressed: () => setState(() => _showsMore = !_showsMore),
              ),
            ),
            // Kept while hidden, so that what was typed is still checked.
            Visibility(
              visible: _showsMore,
              maintainState: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 14,
                children: [
                  TextFormField(
                    controller: _settings,
                    minLines: 3,
                    maxLines: 6,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: filesMono,
                    decoration: const InputDecoration(
                      labelText: 'Settings, one per line',
                      hintText: 'DB_HOST=10.0.0.5',
                      helperText: 'Environment variables. They are kept on the '
                          'server for updates, readable only by root.',
                      helperMaxLines: 3,
                    ),
                    validator: (value) => settingsProblem(value!),
                  ),
                  _field('Folder to keep', _dataFolder, dataFolderProblem,
                      hint: '/var/lib/mysql',
                      help: 'Folder in the container whose files stay after an '
                          'update. Needed for databases.'),
                  CheckboxListTile(
                    value: _isPublic,
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Other computers can reach the port'),
                    subtitle: const Text('Needed to open it in your browser. '
                        'Turn this off for databases.'),
                    onChanged: (value) => setState(() => _isPublic = value!),
                  ),
                ],
              ),
            ),
            FilledButton.icon(
              icon: const Icon(Icons.rocket_launch_rounded, size: 18),
              label: Text(_isStarting ? 'Starting...' : 'Deploy'),
              onPressed: widget.isEnabled && !_isStarting ? _submit : null,
            ),
            const Text(
              'For a private image, save its login under Jenkins & '
              'Connections first.',
              style: TextStyle(color: installerMuted, fontSize: 13),
            ),
          ],
        ),
      );
}

/// Asks for the new version of a container, and who can reach it.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.container});

  final DockerContainer container;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  final _form = GlobalKey<FormState>();
  late final _version = TextEditingController(text: widget.container.version);
  late bool _isPublic = widget.container.publishing!.isPublic;

  @override
  void dispose() {
    _version.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(
          context, (version: _version.text.trim(), isPublic: _isPublic));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text('Update ${widget.container.name}?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Form(
            key: _form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text('${widget.container.image} is not available for a moment. '
                    'If the new version does not start, the earlier one comes '
                    'back.'),
                TextFormField(
                  controller: _version,
                  autofocus: true,
                  autocorrect: false,
                  decoration: const InputDecoration(labelText: 'Version'),
                  validator: (value) => versionProblem(value!.trim()),
                  onFieldSubmitted: (_) => _submit(),
                ),
                CheckboxListTile(
                  value: _isPublic,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Other computers can reach the port'),
                  subtitle: const Text('Needed to open it in your browser.'),
                  onChanged: (value) => setState(() => _isPublic = value!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(onPressed: _submit, child: const Text('Update')),
        ],
      );
}
