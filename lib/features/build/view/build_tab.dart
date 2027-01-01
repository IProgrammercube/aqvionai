import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/browser.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/view/project_files.dart';
import 'package:aqvionai/features/build/view_model/build_view_model.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view/registry_login.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/command_view.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// Leads from the code to an image in the registry, on one server.
class BuildTab extends ConsumerStatefulWidget {
  const BuildTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<BuildTab> createState() => _BuildTabState();
}

class _BuildTabState extends ConsumerState<BuildTab> {
  static const _pages = ['Code', 'Check', 'Image', 'Build'];

  /// Besides the numbers of saved logins.
  static const _none = 0;
  static const _typed = -1;

  late final _provider = buildViewModelProvider(widget.tabId);
  final _form = GlobalKey<FormState>();
  final _registry = GlobalKey<RegistryLoginPickerState>();
  final _scroll = ScrollController();
  final _address = TextEditingController();
  final _branch = TextEditingController();
  final _folder = TextEditingController();
  final _gitUser = TextEditingController();
  final _gitToken = TextEditingController();
  final _dockerfile = TextEditingController();
  final _image = TextEditingController();
  final _version = TextEditingController(text: '1.0');
  final _port = TextEditingController();

  int _page = 0;

  /// Whether GitHub's page for adding the Dockerfile was opened.
  bool _addedAtGitHub = false;
  int? _gitLogin;

  /// The address that came from a saved login, and not from the user.
  String _filledAddress = '';
  bool _savesGitLogin = true;
  bool _isTested = true;
  bool _isDeployed = false;
  bool _isPublic = true;
  final _serverPort = TextEditingController();

  /// What the server is asked to do at the moment.
  String? _busy;
  String? _error;

  /// Why the newest files could not be fetched, shown next to them.
  String? _filesError;
  static const _refreshing = 'Getting the newest files...';

  BuildViewModel get _viewModel => ref.read(_provider.notifier);
  Connections get _logins =>
      ref.read(connectionsViewModelProvider).value ?? const [];
  bool get _canManage =>
      ref.read(accountProvider).value?.canManageServers ?? true;

  @override
  void initState() {
    super.initState();
    // Providers can't be changed while the screen is being built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _viewModel.start(widget.server);
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final controller in [
      _address, _branch, _folder, _gitUser, _gitToken, _dockerfile, _image, //
      _version, _port, _serverPort,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _open(int page) {
    setState(() {
      _page = page;
      _error = _filesError = null;
      _addedAtGitHub = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Shows [what] until [action] has ended. Returns whether it has worked.
  Future<bool> _run(String what, Future<void> Function() action) async {
    setState(() {
      _busy = what;
      _error = null;
    });
    String? error;
    try {
      await action();
    } on SshException catch (e) {
      error = e.message;
    }
    if (!mounted) return false;
    setState(() {
      _busy = null;
      _error = error;
    });
    return error == null;
  }

  Future<bool?> _ask(String title, String text, String action) =>
      showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: filesTheme,
          child: AlertDialog(
            title: Text(title),
            content: Text(text),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(action),
              ),
            ],
          ),
        ),
      );

  List<SavedConnection> get _gitLogins => [
        for (final login in _logins.ofKind(ConnectionKind.git))
          if (login.hasSecret) login,
      ];

  /// Without saved logins, most likely the repository is public.
  int? get _gitValue {
    final logins = _gitLogins;
    final picked = _gitLogin;
    if (picked != null &&
        (picked <= _none || logins.any((login) => login.id == picked))) {
      return picked;
    }
    return logins.isEmpty ? _none : null;
  }

  void _chooseGitLogin(int? id) => setState(() {
        _gitLogin = id;
        final login = _gitLogins.where((login) => login.id == id).firstOrNull;
        if (login == null) return;
        final current = _address.text.trim();
        // Keeps what the user typed.
        if (current.isNotEmpty && current != _filledAddress) return;
        _address.text = _filledAddress = login.details['address'] ?? '';
        _branch.text = login.details['branch'] ?? '';
      });

  Future<void> _check() async {
    if (!_form.currentState!.validate()) return;
    _address.text = cleanAddress(_address.text);
    final value = _gitValue;
    final choice = switch (value) {
      _none || null => const NoLogin(),
      _typed => TypedLogin(
          username: _gitUser.text.trim(),
          secret: _gitToken.text.trim(),
          isSaved: _savesGitLogin && _canManage,
        ),
      final id => SavedLogin(_logins.firstWhere((login) => login.id == id)),
    };
    final earlier = ref.read(_provider).code;
    final worked = await _run(
        'Getting the code...',
        () => _viewModel.checkCode((
              address: _address.text,
              branch: _branch.text.trim(),
              folder: _folder.text
                  .trim()
                  .replaceFirst(RegExp(r'/+$'), ''),
            ), choice));
    if (!worked) return;
    _gitToken.clear();
    final code = ref.read(_provider).code!;
    // What the user has changed stays for the same program.
    final isSame = earlier != null &&
        earlier.source.address == code.source.address &&
        earlier.source.folder == code.source.folder;
    if (code.dockerfile != null || !isSame || _dockerfile.text.isEmpty) {
      _dockerfile.text = code.dockerfile ?? code.suggestion;
    }
    if (!isSame) _port.clear();
    _open(1);
  }

  Future<void> _refresh() async {
    setState(() => _filesError = null);
    final earlier = ref.read(_provider).code!;
    final worked = await _run(_refreshing, _viewModel.refreshCode);
    if (!mounted) return;
    setState(() {
      if (!worked) {
        _filesError = _error;
        _error = null;
        return;
      }
      final code = ref.read(_provider).code!;
      if (code.dockerfile case final theirs?) {
        _dockerfile.text = theirs;
        _addedAtGitHub = false;
      } else if (earlier.dockerfile != null) {
        _dockerfile.text = code.suggestion;
      }
    });
  }

  Future<void> _saveDockerfile() async {
    if (!_form.currentState!.validate()) return;
    final code = ref.read(_provider).code!;
    final confirmed = await _ask(
        'Save the Dockerfile to Git?',
        'This adds the file to ${repositoryName(code.source.address)}, branch '
            '${code.branch}, as a new commit in your name. Everyone who uses '
            'the repository gets it.',
        'Save');
    if (confirmed != true || !mounted) return;
    final saved = await _run('Saving the Dockerfile...',
        () => _viewModel.saveDockerfile(_dockerfile.text));
    if (!saved || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
          const SnackBar(content: Text('The Dockerfile is in Git now.')));
  }

  /// For a token that may not write. The user saves it in the browser.
  Future<void> _addAtGitHub(String page) async {
    if (!_form.currentState!.validate()) return;
    await Clipboard.setData(ClipboardData(text: _dockerfile.text));
    final opened = await ref.read(openInBrowserProvider)(page);
    if (!mounted) return;
    setState(() {
      _addedAtGitHub = opened;
      _error = opened ? null : 'The browser could not be opened.';
    });
  }

  void _toImage() {
    if (!_form.currentState!.validate()) return;
    final port =
        exposedPort(_dockerfile.text) ?? ref.read(_provider).code!.port;
    if (port != null) _port.text = '$port';
    _open(2);
  }

  /// Fills in the image from what a saved login tells.
  void _startImage(SavedConnection login) => setState(() {
        final registry = login.registry!;
        _image.text = [
          if (registry != dockerHub) registry,
          if (login.namespace.isNotEmpty) login.namespace,
          repositoryName(_address.text),
        ].join('/');
      });

  Future<void> _build() async {
    if (!_form.currentState!.validate()) return;
    _image.text = cleanImage(_image.text);
    final code = ref.read(_provider).code!;
    final choice = _registry.currentState!.choice;
    final started = await _run(
        'Starting...',
        () => _viewModel.buildImage((
              source: code.source,
              commit: code.commit,
              branch: code.branch,
              dockerfile: code.dockerfile == null ? _dockerfile.text : null,
              image: _image.text,
              version: _version.text.trim(),
              port: int.parse(_port.text.trim()),
              isTested: _isTested,
            ), choice,
            target: _isDeployed
                ? (port: int.parse(_serverPort.text.trim()), isPublic: _isPublic)
                : null));
    if (started) _open(3);
  }

  String? _required(String? value) =>
      (value ?? '').trim().isEmpty ? 'Fill in this field' : null;

  @override
  Widget build(BuildContext context) {
    ref.watch(connectionsViewModelProvider);
    ref.watch(accountProvider);
    final state = ref.watch(_provider);
    ref.listen(_provider.select((s) => s.changedFingerprint),
        (_, fingerprint) async {
      if (fingerprint == null) return;
      final accepted = await showDialog<bool>(
        context: context,
        builder: (_) => Theme(
          data: filesTheme,
          child: ChangedIdentityDialog(
              host: widget.server.host, fingerprint: fingerprint),
        ),
      );
      if (accepted == true && mounted) {
        await _viewModel.connect(trustedFingerprint: fingerprint);
      }
    });
    // One that runs since before this tab was opened.
    ref.listen(_provider.select((s) => s.isBuilding), (_, isBuilding) {
      if (isBuilding && _page != 3) _open(3);
    });
    if (state.login.isEmpty) {
      return ServerConnectingView(
        serverName: widget.server.name,
        status: state.status,
        notice: state.notice,
        needsKey: state.needsKey,
        onChooseKey: _viewModel.pickKeyFile,
        onConnect: _viewModel.connect,
      );
    }
    return SingleChildScrollView(
      controller: _scroll,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              if (state.status != ConnectionStatus.connected) _offline(state),
              if (state.problem case final problem?) ...[
                ConnectionNoticeBar(notice: (text: problem, isError: true)),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(
                    onPressed: _viewModel.checkServer,
                    child: const Text('Try again'),
                  ),
                ),
              ] else if (!state.isReady && state.job == null)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (state.issue != null && state.job == null)
                _issue(state.issue!)
              else ...[
                _progress(state),
                InstallerCard(
                  child: Form(
                    key: _form,
                    child: Column(
                      // Fields of one page must not become those of another.
                      key: ValueKey(_page),
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        ...switch (_page) {
                          0 => _codePage(),
                          1 => _checkPage(state.code!),
                          2 => _imagePage(),
                          _ => _buildPage(state.job!),
                        },
                        if (_error case final error?)
                          _box(
                            const Color(0xFFFEF2F2),
                            SelectableText(error,
                                style: const TextStyle(
                                    color: filesRed, height: 1.4)),
                          ),
                        for (final note in state.loginNotes)
                          Text(note,
                              style: const TextStyle(color: installerMuted)),
                        if (_page < 3) _buttons(state),
                        if (_page == 2)
                          // Follows what is typed.
                          ListenableBuilder(
                            listenable: Listenable.merge([_version, _port]),
                            builder: (_, _) => _commandPreview(state.code!),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _offline(BuildState state) {
    final isConnecting = state.status == ConnectionStatus.connecting;
    return Row(
      spacing: 12,
      children: [
        Expanded(
          child: state.notice == null
              ? const SizedBox.shrink()
              : ConnectionNoticeBar(notice: state.notice!),
        ),
        FilledButton(
          onPressed: isConnecting ? null : _viewModel.connect,
          child: Text(isConnecting ? 'Connecting...' : 'Reconnect'),
        ),
      ],
    );
  }

  Widget _issue(BuildIssue issue) {
    final (title, details, button, kind) = switch (issue) {
      BuildIssue.rights => (
          'No right to build on this server',
          'This needs root, or a user with sudo without a password.',
          null,
          null
        ),
      BuildIssue.dockerMissing => (
          'Docker is not installed',
          'It builds the image. Install it with the Package Installer, then '
              'come back.',
          'Open Package Installer',
          WorkKind.installer
        ),
      BuildIssue.dockerStopped => (
          'Docker does not run',
          'Start the service "docker" in Services & Logs, then come back.',
          'Open Services & Logs',
          WorkKind.services
        ),
      BuildIssue.gitMissing => (
          'Git is not installed',
          'It gets the code. Install it with the Package Installer, then come '
              'back.',
          'Open Package Installer',
          WorkKind.installer
        ),
    };
    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title, style: installerTitle),
          Text(details, style: const TextStyle(color: installerMuted)),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              if (button != null)
                FilledButton(
                  onPressed: () => ref
                      .read(workspaceProvider.notifier)
                      .open(kind!, server: widget.server),
                  child: Text(button),
                ),
              OutlinedButton(
                onPressed: _viewModel.checkServer,
                child: const Text('Check again'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The four pages, of which earlier ones can be opened again.
  Widget _progress(BuildState state) {
    bool canOpen(int page) =>
        page < _page &&
        _busy == null &&
        !state.isBuilding &&
        (page == 0 || state.code != null);
    return Row(
      spacing: 8,
      children: [
        for (final (i, title) in _pages.indexed)
          Expanded(
            child: InkWell(
              onTap: canOpen(i) ? () => _open(i) : null,
              borderRadius: BorderRadius.circular(8),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 8,
                  children: [
                    Container(
                      height: 4,
                      decoration: BoxDecoration(
                        color: i <= _page ? filesBlue : filesBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Text(
                      '${i + 1}. $title',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: i <= _page ? filesBlue : installerMuted,
                        fontSize: 13,
                        fontWeight:
                            i == _page ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _heading(String title, String text) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Text(title, style: installerTitle),
          Text(text,
              style: const TextStyle(color: installerMuted, height: 1.4)),
        ],
      );

  Widget _buttons(BuildState state) {
    final (label, action) = switch (_page) {
      0 => ('Check the code', _check),
      1 => ('Continue', _toImage),
      _ => ('Build and push', _build),
    };
    final isEnabled =
        _busy == null && state.status == ConnectionStatus.connected;
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (_page > 0)
          OutlinedButton(
            onPressed: _busy == null ? () => _open(_page - 1) : null,
            child: const Text('Back'),
          ),
        FilledButton(
          onPressed: isEnabled ? action : null,
          child: Text(label),
        ),
        if (_busy case final busy?) ...[
          const SizedBox.square(
            dimension: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          Text(busy, style: const TextStyle(color: installerMuted)),
        ],
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController controller,
    String? Function(String? value) check, {
    String? hint,
    String? help,
    bool isSecret = false,
  }) =>
      TextFormField(
        controller: controller,
        obscureText: isSecret,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: help,
          helperMaxLines: 2,
          errorMaxLines: 2,
        ),
        validator: check,
      );

  List<Widget> _codePage() {
    final logins = _gitLogins;
    final value = _gitValue;
    return [
      _heading('Where is the code?',
          'It is fetched and built on ${widget.server.name}.'),
      DropdownButtonFormField<int>(
        key: ValueKey(('git', value, logins.length)),
        initialValue: value,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Git login'),
        hint: const Text('Select a username'),
        items: [
          for (final login in logins)
            DropdownMenuItem(
              value: login.id,
              child: Text('${login.username} (${login.name})',
                  overflow: TextOverflow.ellipsis),
            ),
          const DropdownMenuItem(
              value: _none, child: Text('No login (public repository)')),
          const DropdownMenuItem(
              value: _typed, child: Text('Enter another login')),
        ],
        onChanged: _chooseGitLogin,
        validator: (value) => value == null ? 'Select a login' : null,
      ),
      if (value == _typed) ...[
        FieldPair(
          _field('Username', _gitUser, _required),
          _field('Access token', _gitToken, _required,
              isSecret: true, help: 'Not your password'),
        ),
        if (_canManage)
          _checkbox(
            _savesGitLogin,
            'Save it for next time',
            'Under Jenkins & Connections, once it has worked.',
            (value) => setState(() => _savesGitLogin = value),
          ),
      ],
      _field('Repository address', _address,
          (value) => addressProblem(value!.trim()),
          hint: 'https://github.com/my-company/shop.git'),
      FieldPair(
        _field('Branch (optional)', _branch,
            (value) => branchProblem(value!.trim()),
            help: 'Empty for the main one'),
        _field('Folder (optional)', _folder,
            (value) => folderProblem(value!.trim()),
            hint: 'backend', help: 'If the program is not at the top'),
      ),
    ];
  }

  Widget _checkbox(bool value, String title, String text,
          ValueChanged<bool> onChanged) =>
      Material(
        color: Colors.transparent,
        child: CheckboxListTile(
          value: value,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(title),
          subtitle: Text(text),
          onChanged: (value) => onChanged(value!),
        ),
      );

  List<Widget> _checkPage(CheckedCode code) {
    final isTheirs = code.dockerfile != null;
    return [
      _heading(
          'What we found',
          '${repositoryName(code.source.address)}, branch ${code.branch}, '
              'commit ${code.commit.substring(0, 7)}'),
      CheckList(checks: code.findings),
      const Divider(height: 1),
      ProjectFiles(
        key: ValueKey((code.source, code.branch)),
        code: code,
        isRefreshing: _busy == _refreshing,
        onRefresh: _busy == null &&
                ref.read(_provider).status == ConnectionStatus.connected
            ? _refresh
            : null,
        error: _filesError,
      ),
      const Divider(height: 1),
      const Text('Dockerfile', style: TextStyle(fontWeight: FontWeight.w700)),
      TextFormField(
        key: ValueKey(isTheirs),
        controller: _dockerfile,
        readOnly: isTheirs || _busy != null,
        minLines: 8,
        maxLines: 18,
        autocorrect: false,
        enableSuggestions: false,
        style: filesMono,
        decoration: InputDecoration(
          helperText: isTheirs
              ? 'From your repository. Change it there.'
              : 'Used for this build only, unless you save it to Git. EXPOSE '
                  'is the port inside the container. You choose the one for '
                  'the browser when you deploy it.',
          helperMaxLines: 4,
        ),
        validator: (value) => dockerfileProblem(value!),
      ),
      if (!isTheirs) ...[
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (code.suggestion.isNotEmpty)
              OutlinedButton.icon(
                onPressed: () =>
                    setState(() => _dockerfile.text = code.suggestion),
                icon: const Icon(Icons.restart_alt_rounded, size: 18),
                label: const Text('Back to our suggestion'),
              ),
            if (newDockerfilePage(code.source, code.branch) case final page?)
              OutlinedButton.icon(
                onPressed: _busy == null ? () => _addAtGitHub(page) : null,
                icon: const Icon(Icons.open_in_new_rounded, size: 18),
                label: const Text('Copy and add at GitHub'),
              ),
            OutlinedButton.icon(
              onPressed: _busy == null && _viewModel.canSaveDockerfile
                  ? _saveDockerfile
                  : null,
              icon: const Icon(Icons.save_outlined, size: 18),
              label: const Text('Save it to Git'),
            ),
          ],
        ),
        if (_addedAtGitHub)
          _box(
            const Color(0xFFEFF6FF),
            const Text(
              'The Dockerfile is copied. On the page in your browser:\n'
              '1. Sign in if asked, click into the large empty field and '
              'paste.\n'
              '2. Press Commit changes, and choose to create a new branch and '
              'start a pull request.\n'
              '3. Once it is merged, press Refresh at Project files above.\n'
              'You don\'t have to wait: Continue builds with this Dockerfile '
              'now.',
              style: TextStyle(height: 1.4),
            ),
          ),
        if (!_viewModel.canSaveDockerfile)
          const Text('Saving to Git needs a login. Choose one on the page Code.',
              style: TextStyle(color: installerMuted, fontSize: 13)),
      ],
    ];
  }

  List<Widget> _imagePage() {
    final image = cleanImage(_image.text);
    return [
      _heading('Where should the image go?',
          'It is pushed to your registry, from where any server can run it.'),
      RegistryLoginPicker(
        key: _registry,
        registry: image.isEmpty ? null : registryOf(image),
        namespace: namespaceOf(image),
        allowsNone: false,
        onSavedLogin: _startImage,
      ),
      TextFormField(
        controller: _image,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(
          labelText: 'Image',
          hintText: 'quay.io/my-company/shop',
          errorMaxLines: 2,
        ),
        onChanged: (_) => setState(() {}),
        validator: (value) =>
            imageProblem(value!.trim()) ??
            (namespaceOf(cleanImage(value)).isEmpty
                ? 'Enter your organisation too, such as quay.io/my-company/shop'
                : null),
      ),
      FieldPair(
        _field('Version', _version, (value) => versionProblem(value!.trim()),
            help: 'Use a new one each time, so you can go back'),
        _field('Port of the program', _port,
            (value) => portProblem(value!.trim()),
            help: 'Where it listens inside the container'),
      ),
      _checkbox(
        _isTested,
        'Test the image before pushing it',
        'Starts it once on the server and checks that it answers. If not, '
            'nothing is pushed. Turn this off if it needs a database.',
        (value) => setState(() => _isTested = value),
      ),
      _checkbox(
        _isDeployed,
        'Deploy it after pushing',
        'Runs it on ${widget.server.name} as soon as it is pushed. Keep the '
            'app open until then. If it already runs there, you are asked '
            'before it is updated.',
        (value) => setState(() => _isDeployed = value),
      ),
      if (_isDeployed) ..._deployFields(),
    ];
  }

  Widget _commandPreview(CheckedCode code) {
    String orElse(String text, String name) =>
        text.trim().isEmpty ? '<$name>' : text.trim();
    final username = switch (_registry.currentState?.choice) {
      SavedLogin(:final login) => login.username,
      TypedLogin(:final username) => username,
      _ => '',
    };
    final (:steps, :commands) = _viewModel.explain((
      source: code.source,
      commit: code.commit,
      branch: code.branch,
      dockerfile: null,
      image: orElse(cleanImage(_image.text), 'image'),
      version: orElse(_version.text, 'version'),
      port: int.tryParse(_port.text.trim()) ?? 0,
      isTested: _isTested,
    ), orElse(username, 'username'));
    return CommandView(
      title: 'Commands that will run',
      steps: steps,
      step: -1,
      outcome: JobOutcome.running,
      commands: commands,
    );
  }

  /// How the test of the image went, with what the server said.
  List<Widget> _testResult(BuildJob job) {
    final answer = job.testAnswer;
    final isError = answer != null && answer >= 500;
    return [
      if (job.isTestPassed)
        _box(
          isError ? const Color(0xFFFFF7ED) : const Color(0xFFF0FDF4),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              Text(
                  isError
                      ? 'The program runs, but answers with an error'
                      : 'Test passed',
                  style: TextStyle(
                      color: isError
                          ? const Color(0xFF9A3412)
                          : const Color(0xFF15803D),
                      fontWeight: FontWeight.w700)),
              Text('It started and answers on port ${job.plan.port}'
                  '${answer == null ? '' : ' (HTTP $answer)'}.'),
            ],
          ),
        ),
      if (job.testLines.isNotEmpty) ...[
        const Text('Output of the test',
            style: TextStyle(fontWeight: FontWeight.w700)),
        ServerOutput(lines: job.testLines, height: 150),
      ],
    ];
  }

  /// Asks once more, as the user now knows that the image is good.
  Widget _deployQuestion(BuildJob job) {
    final isPushed = job.outcome == JobOutcome.succeeded;
    final server = widget.server.name;
    final deployed = ref.read(_provider).deployed;
    return _box(
      const Color(0xFFEFF6FF),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
              deployed != null
                  ? 'Update ${deployed.name} on $server to ${job.plan.version}'
                      '${isPushed ? '' : ' after pushing'}?'
                  : isPushed
                      ? 'Do you want to deploy it on $server now?'
                      : 'Do you want to deploy it on $server after pushing?',
              style: const TextStyle(fontWeight: FontWeight.w700)),
          if (deployed != null)
            Text(
              'Version ${deployed.version} is there now'
              '${deployed.isWorking ? '' : ', but does not work'}. The new '
              'one keeps port ${deployed.port} and all settings. It stops for '
              'a moment, and if the new one fails, the earlier one comes back.',
              style: const TextStyle(height: 1.4),
            )
          else
            ..._deployFields(),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: () {
                  if (deployed != null) {
                    return setState(_viewModel.updateDeployed);
                  }
                  if (!_form.currentState!.validate()) return;
                  setState(() => _viewModel.deployTo((
                        port: int.parse(_serverPort.text.trim()),
                        isPublic: _isPublic,
                      )));
                },
                child: Text(deployed == null ? 'Yes, deploy' : 'Yes, update'),
              ),
              OutlinedButton(
                onPressed: () => setState(_viewModel.skipDeploying),
                child: const Text('Not now'),
              ),
              if (isPushed)
                TextButton(
                  onPressed: () => _viewModel.deploy(job.plan),
                  child: const Text('More options'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _deployedNote(DeployedImage deployed) => _box(
        deployed.isWorking ? const Color(0xFFF0FDF4) : const Color(0xFFFFF7ED),
        Text(
          '${deployed.name} ${deployed.version} is deployed on '
          '${widget.server.name}, port ${deployed.port}'
          '${deployed.isWorking ? '. Nothing more to do.' : ', but does not '
              'work. Docker shows why.'}',
          style: const TextStyle(fontWeight: FontWeight.w700, height: 1.4),
        ),
      );

  List<Widget> _deployFields() => [
        _field('Server port', _serverPort,
            (value) => portProblem(value!.trim()),
            hint: '8085',
            help: 'For the browser. Each container needs its own.'),
        _checkbox(
          _isPublic,
          'Other computers can reach the port',
          'Needed to open it in your browser. The port must also be open in '
              'the cloud, such as in the AWS security group.',
          (value) => setState(() => _isPublic = value),
        ),
      ];

  List<Widget> _buildPage(BuildJob job) {
    final BuildJob(:plan, :outcome) = job;
    final isConnected =
        ref.read(_provider).status == ConnectionStatus.connected;
    final hasCode = ref.read(_provider).code != null;
    return [
      _heading(
          switch (outcome) {
            JobOutcome.running => 'Building ${plan.name}',
            JobOutcome.succeeded => '${plan.name} is built and pushed',
            JobOutcome.failed when job.versionExists =>
              'Version ${plan.version} is already there',
            JobOutcome.failed => '${plan.name} was not pushed',
          },
          '${plan.image}:${plan.version}'),
      JobStepsWithCommands(
        steps: plan.steps,
        step: job.step,
        outcome: outcome,
        commands: job.commands,
      ),
      if (job.message case final message?)
        _box(
          const Color(0xFFFEF2F2),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              if (job.step >= 0 && job.step == plan.steps.indexOf(testStep))
                const Text('Test failed',
                    style: TextStyle(
                        color: filesRed, fontWeight: FontWeight.w700)),
              SelectableText(message,
                  style: const TextStyle(color: filesRed, height: 1.4)),
            ],
          ),
        ),
      ..._testResult(job),
      if (outcome == JobOutcome.succeeded)
        _box(
          const Color(0xFFF0FDF4),
          PathLine(
              title: 'Your image', path: '${plan.image}:${plan.version}'),
        ),
      if (_viewModel.asksToDeploy)
        _deployQuestion(job)
      else if (outcome == JobOutcome.succeeded)
        if (_viewModel.isDeployed)
          _deployedNote(ref.read(_provider).deployed!)
        else if (_viewModel.isDeployStarted)
          const Text('The deployment was started. Docker shows how it goes.',
              style: TextStyle(color: installerMuted)),
      if (outcome == JobOutcome.running)
        Text(
          isConnected
              ? 'This runs on the server and can take some minutes. You can '
                  'use other screens meanwhile.'
              : 'Reconnect to see how it went.',
          style: const TextStyle(color: installerMuted, fontSize: 13),
        ),
      if (outcome == JobOutcome.running && _viewModel.deployPort != null)
        Wrap(
          spacing: 10,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Then it is deployed on port ${_viewModel.deployPort}.',
                style: const TextStyle(color: installerMuted, fontSize: 13)),
            TextButton(
              onPressed: () => setState(_viewModel.skipDeploying),
              child: const Text('Skip deploying'),
            ),
          ],
        ),
      if (job.testLines.isNotEmpty)
        const Text('Whole output',
            style: TextStyle(fontWeight: FontWeight.w700)),
      ServerOutput(lines: job.lines),
      if (outcome != JobOutcome.running)
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (outcome == JobOutcome.succeeded) ...[
              if (_viewModel.isDeployed || _viewModel.isDeployStarted)
                FilledButton(
                  onPressed: _viewModel.showDocker,
                  child: const Text('Show it in Docker'),
                )
              else if (!_viewModel.asksToDeploy &&
                  ref.read(_provider).isLookedUp)
                FilledButton.icon(
                  onPressed: () => _viewModel.deploy(plan),
                  icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                  label: const Text('Deploy it now'),
                ),
              OutlinedButton(
                onPressed: () => _open(0),
                child: const Text('Build a new version'),
              ),
            ] else if (job.versionExists) ...[
              FilledButton.icon(
                onPressed: () => _viewModel.deploy(plan),
                icon: const Icon(Icons.rocket_launch_rounded, size: 18),
                label: Text('Deploy ${plan.version}'),
              ),
              OutlinedButton(
                onPressed: () => _open(hasCode ? 2 : 0),
                child: const Text('Enter a new version'),
              ),
            ] else ...[
              if (hasCode && job.needsLogin)
                FilledButton(
                  onPressed: () => _open(2),
                  child: const Text('Change the login'),
                ),
              if (job.canRetry)
                OutlinedButton(
                  onPressed: isConnected && _busy == null
                      ? () => _run('Starting...', _viewModel.retry)
                      : null,
                  child: const Text('Try again'),
                ),
              OutlinedButton(
                onPressed: () => _open(0),
                child: const Text('Check the code again'),
              ),
            ],
          ],
        ),
    ];
  }

  Widget _box(Color color, Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
        child: child,
      );
}
