import 'package:flutter/material.dart';

import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view/registry_login.dart';
import 'package:aqvionai/features/docker/view_model/deploy_draft.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';

/// Asks what to run. [onDeploy] returns whether the server has started.
class DeployForm extends StatefulWidget {
  const DeployForm({
    super.key,
    required this.isEnabled,
    required this.onDeploy,
    this.draft,
  });

  /// Fills in the form.
  final DeployDraft? draft;
  final bool isEnabled;
  final Future<bool> Function(Deployment deployment, LoginChoice choice)
  onDeploy;

  @override
  State<DeployForm> createState() => _DeployFormState();
}

class _DeployFormState extends State<DeployForm> {
  final _form = GlobalKey<FormState>();
  final _login = GlobalKey<RegistryLoginPickerState>();
  late final _name = TextEditingController(text: widget.draft?.name);
  late final _image = TextEditingController(text: widget.draft?.image);
  late final _version = TextEditingController(
    text: widget.draft?.version ?? 'latest',
  );
  final _port = TextEditingController();
  late final _containerPort = TextEditingController(
    text: '${widget.draft?.containerPort ?? 80}',
  );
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

  /// What [_startImage] filled in, which is not a whole image yet.
  String _imageStart = '';

  /// Fills in the part of the image that a saved login tells.
  void _startImage(SavedConnection login) => setState(() {
    final registry = login.registry!;
    _imageStart = [
      if (registry != dockerHub) registry,
      if (login.namespace.isNotEmpty) login.namespace,
      '',
    ].join('/');
    _image.text = _imageStart;
  });

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    String text(TextEditingController controller) => controller.text.trim();
    _image.text = cleanImage(_image.text);
    final choice = _login.currentState!.choice;
    setState(() => _isStarting = true);
    final started = await widget.onDeploy(
      Deployment(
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
      ),
      choice,
    );
    if (!mounted) return;
    setState(() => _isStarting = false);
    // They can hold passwords, so they don't stay on the screen. The rest does,
    // for another try.
    if (started) {
      _settings.clear();
      _login.currentState?.clear();
    }
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String? Function(String value) check, {
    String? hint,
    String? help,
    bool isNumber = false,
    ValueChanged<String>? onChanged,
  }) => TextFormField(
    controller: controller,
    onChanged: onChanged,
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
        _field(
          'Image',
          _image,
          (value) =>
              _imageStart.isNotEmpty &&
                  cleanImage(value) == cleanImage(_imageStart)
              ? 'Add the name of the image at the end'
              : imageProblem(value),
          hint: 'quay.io/my-company/shop',
          onChanged: (_) => setState(() {}),
        ),
        _field('Version', _version, versionProblem, hint: '1.0'),
        if (cleanImage(_image.text) case final image)
          RegistryLoginPicker(
            key: _login,
            registry: image.isEmpty ? null : registryOf(image),
            namespace: namespaceOf(image),
            earlierUser: widget.draft?.username,
            onSavedLogin: _startImage,
          ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            Expanded(
              child: _field(
                'Server port',
                _port,
                portProblem,
                hint: '8081',
                help: 'For the browser. Each container needs its own.',
                isNumber: true,
              ),
            ),
            Expanded(
              child: _field(
                'Container port',
                _containerPort,
                portProblem,
                help: 'Inside. Corrected if the program uses another one.',
                isNumber: true,
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            icon: Icon(
              _showsMore
                  ? Icons.expand_less_rounded
                  : Icons.expand_more_rounded,
            ),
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
                  helperText:
                      'Environment variables. They are kept on the '
                      'server for updates, readable only by root.',
                  helperMaxLines: 3,
                ),
                validator: (value) => settingsProblem(value!),
              ),
              _field(
                'Folder to keep',
                _dataFolder,
                dataFolderProblem,
                hint: '/var/lib/mysql',
                help:
                    'Folder in the container whose files stay after an '
                    'update. Needed for databases.',
              ),
              CheckboxListTile(
                value: _isPublic,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: const Text('Other computers can reach the port'),
                subtitle: const Text(
                  'Needed to open it in your browser. '
                  'Turn this off for databases.',
                ),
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
      ],
    ),
  );
}

/// Asks for the new version of a container, and who can reach it.
class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.container, this.version});

  final DockerContainer container;

  /// The new version, if it is known.
  final String? version;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  final _form = GlobalKey<FormState>();
  final _login = GlobalKey<RegistryLoginPickerState>();
  late final _version = TextEditingController(
    text: widget.version ?? widget.container.version,
  );
  late bool _isPublic = widget.container.publishing!.isPublic;

  @override
  void dispose() {
    _version.dispose();
    super.dispose();
  }

  void _submit() {
    if (_form.currentState!.validate()) {
      Navigator.pop(context, (
        version: _version.text.trim(),
        isPublic: _isPublic,
        login: _login.currentState!.choice,
      ));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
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
            Text(
              '${widget.container.image} is not available for a moment. '
              'If the new version does not start, the earlier one comes '
              'back.',
            ),
            TextFormField(
              controller: _version,
              autofocus: true,
              autocorrect: false,
              decoration: const InputDecoration(labelText: 'Version'),
              validator: (value) => versionProblem(value!.trim()),
              onFieldSubmitted: (_) => _submit(),
            ),
            RegistryLoginPicker(
              key: _login,
              registry: registryOf(widget.container.image),
              namespace: namespaceOf(widget.container.image),
              earlierUser: widget.container.registryUser,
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
        child: const Text('Cancel'),
      ),
      FilledButton(onPressed: _submit, child: const Text('Update')),
    ],
  );
}
