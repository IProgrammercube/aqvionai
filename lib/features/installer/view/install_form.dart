import 'package:flutter/material.dart';

import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_disk.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view/location_picker.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';

/// Everything about one package on one server: what is there, and what to
/// install or uninstall.
class InstallForm extends StatefulWidget {
  const InstallForm({
    super.key,
    required this.package,
    required this.server,
    required this.info,
    required this.isEnabled,
    required this.isChecking,
    required this.onCheck,
    required this.onChooseScript,
    required this.onInstall,
    required this.onRunScript,
    required this.onUninstall,
    required this.onFreeSpace,
  });

  final ServerPackage package;
  final SavedServer server;
  final ServerInfo info;

  /// False while disconnected or while something is being installed.
  final bool isEnabled;
  final bool isChecking;
  final VoidCallback onCheck;
  final Future<String?> Function() onChooseScript;
  final ValueChanged<InstallOptions> onInstall;
  final ValueChanged<String> onRunScript;
  final VoidCallback onUninstall;
  final VoidCallback onFreeSpace;

  @override
  State<InstallForm> createState() => _InstallFormState();
}

class _InstallFormState extends State<InstallForm> {
  late String? _version = widget.package.defaultVersion;
  bool _compose = true;
  bool _startOnBoot = true;
  bool _withoutSudo = false;
  late bool _addSwap = widget.info.canAddSwap;
  late ServerLocation _swap = (
    mount: _info.swapDisks.firstOrNull?.mount ?? '/',
    name: 'swap',
  );

  /// Chosen for the user if the system's own folders are too full.
  late bool _useFolder = _canUseFolder && !_info.hasRoomFor(_package);
  late ServerLocation _location = (
    mount: _info.bestDisks.firstOrNull?.mount ?? '/',
    name: _package.folderUse == FolderUse.data
        ? '${_package.name}-data'
        : _package.name,
  );

  final _script = TextEditingController();
  bool _isReviewed = false;

  ServerPackage get _package => widget.package;
  ServerInfo get _info => widget.info;

  /// Docker keeps the folder it was given earlier.
  bool get _canUseFolder =>
      _package.folderUse != null &&
      _info.bestDisks.isNotEmpty &&
      !_info.folders.containsKey(_package);

  ServerLocation? get _chosenLocation =>
      _canUseFolder && _useFolder && !_hasScript ? _location : null;
  ServerLocation? get _chosenSwap =>
      _info.canAddSwap && _addSwap && !_hasScript ? _swap : null;

  bool get _hasScript => _script.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    // A changed script must be reviewed again.
    var text = '';
    _script.addListener(() {
      if (_script.text == text) return;
      text = _script.text;
      setState(() => _isReviewed = false);
    });
  }

  @override
  void didUpdateWidget(InstallForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_info.canAddSwap) _addSwap = false;
    // A disk can be gone or full after another check.
    if (_info.bestDisks.every((d) => d.mount != _location.mount)) {
      _useFolder = false;
      _location = (
        mount: _info.bestDisks.firstOrNull?.mount ?? '/',
        name: _location.name,
      );
    }
    if (_info.canAddSwap &&
        _info.swapDisks.every((d) => d.mount != _swap.mount)) {
      _swap = (mount: _info.swapDisks.first.mount, name: _swap.name);
    }
  }

  @override
  void dispose() {
    _script.dispose();
    super.dispose();
  }

  Future<void> _chooseScript() async {
    try {
      final text = await widget.onChooseScript();
      if (text != null && mounted) _script.text = text;
    } on SshException catch (e) {
      if (mounted) showErrorMessage(context, e.message);
    }
  }

  Future<void> _submit() async {
    if (_hasScript) return widget.onRunScript(_script.text);
    if (_info.isShortOfMemory && _chosenSwap == null) {
      final choice = await showDialog<_MemoryChoice>(
        context: context,
        builder: (_) => Theme(
          data: filesTheme,
          child: _MemoryDialog(canAddSwap: _info.canAddSwap),
        ),
      );
      if (choice == null || !mounted) return;
      if (choice == _MemoryChoice.addSwap) {
        // Lets the user choose the disk and folder first.
        return setState(() => _addSwap = true);
      }
    }
    widget.onInstall((
      version: _version,
      compose: _package == ServerPackage.docker &&
          _info.offersCompose &&
          _compose,
      startOnBoot: _startOnBoot,
      withoutSudo: _withoutSudo,
      location: _chosenLocation,
      swap: _chosenSwap,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final installed = _info.installed[_package];
    // Several Java versions can be installed next to each other.
    final canInstall =
        installed == null || _package.defaultVersion != null;
    final location = _chosenLocation;
    final swap = _chosenSwap;
    final checks = _info.checks(_package, location: location, swap: swap);
    // The own folders of the system can be full while another disk is not.
    final isSuitable = _info.family != null &&
        _info.offers(_package) &&
        _info.isAllowed;
    final areNamesValid = [location, swap]
        .nonNulls
        .every((l) => folderNameProblem(l.name) == null);
    // Docker's data and swap would otherwise share a folder.
    final areFoldersDifferent = location == null || location != swap;
    final isPossible =
        checks.every((check) => check.result != CheckResult.problem);

    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 18,
        children: [
          const Text('Server details', style: installerTitle),
          FieldPair(
            _Fact('Server', widget.server.host),
            _Fact('SSH user', _info.user),
          ),
          FieldPair(
            _Fact('Operating system', _info.system),
            // Amazon Linux offers only its own version of Docker.
            canInstall &&
                    (_package.defaultVersion != null ||
                        _package.versions.isNotEmpty &&
                            _info.family != LinuxFamily.amazon)
                ? _versionField()
                : _Fact('Version', installed?.version ?? 'Latest available'),
          ),
          if (installed != null) _installedNotice(installed),
          if (canInstall) ...[
            CheckList(checks: checks),
            if (_info.isAllowed && _info.family != null)
              OutlinedButton.icon(
                icon: const Icon(Icons.cleaning_services_rounded, size: 18),
                label: const Text('Free up space'),
                onPressed: widget.isEnabled ? widget.onFreeSpace : null,
              ),
            if (_package.note case final note?)
              Text(note,
                  style: const TextStyle(color: installerMuted, height: 1.4)),
            if (isSuitable) ...[
              _ownScript(),
              if (!_hasScript) ...[
                if (_canUseFolder)
                  _locationChoice()
                else if (_package.folderUse == null)
                  Text(
                    '${_package.label} is always installed in the system\'s '
                    'own folders, so that updates and uninstalling work.',
                    style: const TextStyle(color: installerMuted, height: 1.4),
                  ),
                _options(),
                if (swap != null)
                  LocationPicker(
                    key: const ValueKey('swap'),
                    title: 'Folder for the swap (extra memory)',
                    disks: _info.swapDisks,
                    location: swap,
                    isEnabled: widget.isEnabled,
                    onChanged: (value) => setState(() => _swap = value),
                  ),
                if (!areFoldersDifferent)
                  const Text('Choose different folders for the two.',
                      style: TextStyle(color: filesRed)),
              ],
            ],
          ],
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 10,
              runSpacing: 10,
              children: [
                OutlinedButton(
                  onPressed: widget.isEnabled && !widget.isChecking
                      ? widget.onCheck
                      : null,
                  child:
                      Text(widget.isChecking ? 'Checking...' : 'Check server'),
                ),
                if (installed != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(foregroundColor: filesRed),
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    label: const Text('Uninstall'),
                    onPressed: widget.isEnabled &&
                            _info.isAllowed &&
                            _info.family != null &&
                            (installed.packages.isNotEmpty || _isInFolder)
                        ? widget.onUninstall
                        : null,
                  ),
                if (canInstall)
                  FilledButton(
                    onPressed: widget.isEnabled &&
                            isPossible &&
                            areNamesValid &&
                            areFoldersDifferent &&
                            (!_hasScript || _isReviewed)
                        ? _submit
                        : null,
                    child: Text(_hasScript
                        ? 'Run my script'
                        : 'Install ${_package.label}'
                            '${_package.defaultVersion == null ? '' : ' $_version'}'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _versionField() => Labelled(
        label: '${_package.label} version',
        child: DropdownButtonFormField<String?>(
          initialValue: _version,
          isExpanded: true,
          items: [
            if (_package.defaultVersion == null)
              const DropdownMenuItem(child: Text('Latest stable')),
            for (final version in _package.versions)
              DropdownMenuItem(value: version, child: Text(version)),
          ],
          // Their own script decides the version itself.
          onChanged: _hasScript
              ? null
              : (version) => setState(() => _version = version),
        ),
      );

  /// Whether this app installed the program itself in a folder.
  bool get _isInFolder =>
      _package.folderUse == FolderUse.program &&
      _info.folders.containsKey(_package);

  Widget _installedNotice(InstalledPackage installed) {
    final label = _package.label;
    final text = installed.packages.isEmpty && !_isInFolder
        ? '$label ${installed.version} is on this server, but was not '
            'installed with the system\'s packages. Remove it the way it was '
            'installed.'
        : '$label ${installed.version} is installed.'
            '${_package.versions.isEmpty || _package.defaultVersion != null ? '' : ' To change to another version, uninstall it first.'}';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(9),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 6,
        children: [
          Text(text,
              style: const TextStyle(color: installerGreen, height: 1.4)),
          if (_info.folders[_package] case final folder?)
            PathLine(
                title: _isInFolder ? 'Folder' : 'Images and data',
                path: folder),
          if (_package == ServerPackage.java)
            if (_info.javaHome case final home?) ...[
              if (home != _info.folders[_package])
                PathLine(title: 'JAVA_HOME', path: home),
              const PathLine(
                  title: 'JAVA_HOME and PATH are set in', path: javaPathFile),
            ],
        ],
      ),
    );
  }

  Widget _locationChoice() {
    final isData = _package.folderUse == FolderUse.data;
    final standard = isData
        ? 'Standard folder of ${_package.label}'
        : 'Standard folders of the system';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Text(
            isData
                ? 'Where to keep images and data'
                : 'Where to install ${_package.label}',
            style: const TextStyle(fontWeight: FontWeight.w600)),
        RadioGroup<bool>(
          groupValue: _useFolder,
          onChanged: (value) => setState(() => _useFolder = value!),
          child: Column(
            children: [
              RadioListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: false,
                title: Text(
                    _info.hasRoomFor(_package)
                        ? '$standard (recommended)'
                        : '$standard: not enough space',
                    style: const TextStyle(fontSize: 14.5)),
                subtitle: isData
                    ? null
                    : const Text('Updated together with the system'),
              ),
              RadioListTile(
                contentPadding: EdgeInsets.zero,
                dense: true,
                value: true,
                title: const Text('A new folder that I choose',
                    style: TextStyle(fontSize: 14.5)),
                subtitle: isData
                    ? const Text('Docker itself still goes to the main disk')
                    : Text(_package == ServerPackage.java
                        ? 'Downloaded from Amazon Corretto, a free OpenJDK. '
                            'Not updated with the system.'
                        : 'Node.js $nodeFolderVersion, downloaded from '
                            'nodejs.org. Not updated with the system.'),
              ),
            ],
          ),
        ),
        if (_useFolder)
          LocationPicker(
            key: const ValueKey('location'),
            title: isData
                ? 'Folder for ${_package.label}\'s images and data'
                : 'Folder for ${_package.label}',
            disks: _info.bestDisks,
            location: _location,
            isEnabled: widget.isEnabled,
            onChanged: (value) => setState(() => _location = value),
          ),
      ],
    );
  }

  Widget _ownScript() => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: filesBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          title: const Text('Use my own install script (optional)',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          shape: const Border(),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          expandedCrossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'If you add a script, it runs instead of the automatic '
              'installation, and the version and install options don\'t apply.',
              style: TextStyle(color: installerMuted, height: 1.4),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.upload_file_rounded, size: 19),
              label: const Text('Choose script (.sh)'),
              onPressed: _chooseScript,
            ),
            const SizedBox(height: 12),
            Labelled(
              label: 'Or paste it here',
              child: TextField(
                controller: _script,
                minLines: 6,
                maxLines: 14,
                autocorrect: false,
                enableSuggestions: false,
                style: filesMono,
                decoration: const InputDecoration(hintText: '#!/bin/bash'),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: const Text(
                  'I have reviewed this script. It runs with root access.'),
              value: _isReviewed,
              onChanged: _hasScript
                  ? (value) => setState(() => _isReviewed = value!)
                  : null,
            ),
          ],
        ),
      );

  Widget _options() {
    final isDocker = _package == ServerPackage.docker;
    return Column(
      children: [
        if (isDocker && _info.offersCompose)
          _option('Install Docker Compose plugin', _compose,
              (value) => _compose = value),
        if (_package.hasService)
          _option('Start ${_package.label} when the server starts',
              _startOnBoot, (value) => _startOnBoot = value),
        if (isDocker && _info.user != 'root')
          _option(
              'Allow ${_info.user} to run Docker without sudo '
              '(grants root-level access)',
              _withoutSudo,
              (value) => _withoutSudo = value),
        if (_info.canAddSwap)
          _option(
              'Add $swapGigabytes GB of swap first: disk space used as extra '
              'memory, so that the installation is not stopped (recommended)',
              _addSwap,
              (value) => _addSwap = value),
      ],
    );
  }

  Widget _option(String text, bool value, ValueChanged<bool> onChanged) =>
      CheckboxListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        controlAffinity: ListTileControlAffinity.leading,
        title: Text(text, style: const TextStyle(fontSize: 14.5)),
        value: value,
        onChanged: (value) => setState(() => onChanged(value!)),
      );
}

/// Something the app already knows, so the user can't change it here.
class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Labelled(
        label: label,
        child: Container(
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: 48),
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            border: Border.all(color: const Color(0xFFE2E8F0)),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(value),
        ),
      );
}

enum _MemoryChoice { addSwap, installAnyway }

/// Asks what to do on a server with little memory and no swap.
class _MemoryDialog extends StatelessWidget {
  const _MemoryDialog({required this.canAddSwap});

  final bool canAddSwap;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Not enough memory'),
        content: SizedBox(
          width: 440,
          child: Text(canAddSwap
              ? 'This server has little memory and no swap, so the '
                  'installation may be stopped halfway. You can add '
                  '$swapGigabytes GB of swap and choose the disk and folder '
                  'for it.'
              : 'This server has little memory and no swap, so the '
                  'installation may be stopped halfway. Adding swap needs '
                  '${swapGigabytes + 1} GB of free space on one disk. Free up '
                  'space first, or use a larger server.'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, _MemoryChoice.installAnyway),
            child: const Text('Install anyway'),
          ),
          if (canAddSwap)
            FilledButton(
              onPressed: () => Navigator.pop(context, _MemoryChoice.addSwap),
              child: const Text('Choose folder for swap'),
            ),
        ],
      );
}
