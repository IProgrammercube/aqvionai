import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/browser.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/core/widgets/messages.dart';
import 'package:aqvionai/features/build/model/build.dart';
import 'package:aqvionai/features/build/model/stack.dart';
import 'package:aqvionai/features/build/view/git_login_fields.dart';
import 'package:aqvionai/features/build/view/stack_groups.dart';
import 'package:aqvionai/features/build/view_model/stack_view_model.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/docker/model/container.dart';
import 'package:aqvionai/features/docker/model/login_choice.dart';
import 'package:aqvionai/features/docker/view/registry_login.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/view/command_view.dart';
import 'package:aqvionai/features/installer/view/installer_widgets.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart'
    show JobOutcome;
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';
import 'package:aqvionai/features/workspace/view_model/workspace_view_model.dart';

/// What the user enters for one service.
class _ServiceInput {
  final name = TextEditingController();
  final folder = TextEditingController();
  final dockerfile = TextEditingController();
  final image = TextEditingController();
  final version = TextEditingController(text: '1.0');
  final port = TextEditingController();
  final serverPort = TextEditingController();
  final settings = TextEditingController();
  bool isBuilt = true;
  bool usesDatabase = false;
  bool usesRedis = false;

  List<TextEditingController> get all =>
      [name, folder, dockerfile, image, version, port, serverPort, settings];
}

/// Leads from the code of several services to a group that runs on one server.
class StackTab extends ConsumerStatefulWidget {
  const StackTab({super.key, required this.tabId, required this.server});

  final int tabId;
  final SavedServer server;

  @override
  ConsumerState<StackTab> createState() => _StackTabState();
}

class _StackTabState extends ConsumerState<StackTab> {
  static const _pages = ['Services', 'Check', 'Images', 'Run', 'Build'];
  static const _codePage = 0;
  static const _imagePage = 2;
  static const _jobPage = 4;

  late final _provider = stackViewModelProvider(widget.tabId);
  final _form = GlobalKey<FormState>();
  final _registry = GlobalKey<RegistryLoginPickerState>();
  final _scroll = ScrollController();
  final _gitLogin = GitLoginInput();
  final _address = TextEditingController();
  final _branch = TextEditingController();
  final _name = TextEditingController();
  final _databaseName = TextEditingController(text: 'app');
  final _databasePassword = TextEditingController();

  /// As many as the user ever asked for. Only the first [_count] are used.
  final _inputs = [for (var i = 0; i < fewestServices; i++) _ServiceInput()];
  int _count = fewestServices;
  List<_ServiceInput> get _services => _inputs.sublist(0, _count);

  /// Chosen on the page Images, and needed after it.
  LoginChoice _registryLogin = const NoLogin();
  StackDatabase? _database;
  bool _isPublic = true;
  bool _isTested = true;
  bool _isDeployed = true;

  int _page = 0;

  /// What came from a saved login, and not from the user.
  String _filledAddress = '';

  /// What the server is asked to do at the moment.
  String? _busy;
  String? _busyGroup;
  String? _error;

  /// Whether [_error] is about keeping the Compose file, which is far below.
  bool _isFileError = false;

  /// Whether GitHub's page for the Compose file was opened.
  bool _addedAtGitHub = false;

  StackViewModel get _viewModel => ref.read(_provider.notifier);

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
    _gitLogin.dispose();
    for (final controller in [
      _address, _branch, _name, _databaseName, _databasePassword, //
      for (final input in _inputs) ...input.all,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _open(int page) {
    setState(() {
      _page = page;
      _error = null;
      _addedAtGitHub = false;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  /// Checks the fields of the page, and shows the first wrong one, as it can be
  /// far away from the button.
  bool _isValid() {
    final wrong = _form.currentState!.validateGranularly().toList();
    if (wrong.isEmpty) return true;
    double top(FormFieldState<Object?> field) =>
        (field.context.findRenderObject()! as RenderBox)
            .localToGlobal(Offset.zero)
            .dy;
    wrong.sort((a, b) => top(a).compareTo(top(b)));
    Scrollable.ensureVisible(wrong.first.context,
        alignment: 0.3, duration: const Duration(milliseconds: 250));
    return false;
  }

  /// Shows [what] until [action] has ended. Returns whether it has worked.
  Future<bool> _run(String what, Future<void> Function() action) async {
    setState(() {
      _busy = what;
      _error = null;
      _isFileError = false;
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

  void _setCount(int count) => setState(() {
        while (_inputs.length < count) {
          _inputs.add(_ServiceInput());
        }
        _count = count;
      });

  void _useGitLogin(SavedConnection login) {
    final current = _address.text.trim();
    // Keeps what the user typed.
    if (current.isNotEmpty && current != _filledAddress) return;
    _address.text = _filledAddress = login.details['address'] ?? '';
    _branch.text = login.details['branch'] ?? '';
  }

  static String _folderOf(String text) =>
      text.trim().replaceFirst(RegExp(r'/+$'), '');

  Future<void> _check() async {
    if (!_isValid()) return;
    _address.text = cleanAddress(_address.text);
    final earlier = ref.read(_provider).code;
    final worked = await _run(
        'Getting the code...',
        () => _viewModel.checkCode((
              address: _address.text,
              branch: _branch.text.trim(),
              services: [
                for (final input in _services)
                  (
                    name: input.name.text.trim(),
                    folder: _folderOf(input.folder.text)
                  ),
              ],
            ), _gitLogin.choice(ref)));
    if (!worked) return;
    _gitLogin.token.clear();
    _takeOver(ref.read(_provider).code!, earlier);
    _open(1);
  }

  /// Fills in what was found. What the user has changed stays for the same
  /// services.
  void _takeOver(CheckedStack code, CheckedStack? earlier) {
    final isSame = earlier != null &&
        earlier.source.address == code.source.address &&
        earlier.services.map((s) => (s.name, s.folder)).join() ==
            code.services.map((s) => (s.name, s.folder)).join();
    for (final (i, service) in code.services.indexed) {
      final input = _services[i];
      if (service.dockerfile != null ||
          !isSame ||
          input.dockerfile.text.isEmpty) {
        input.dockerfile.text = service.dockerfile ?? service.suggestion;
      }
    }
    if (isSame) return;
    _database =
        code.services.map((s) => s.database).whereType<StackDatabase>().firstOrNull;
    final name = code.services
        .where((s) => s.database == _database)
        .map((s) => s.databaseName)
        .whereType<String>()
        .firstOrNull;
    if (name != null && databaseNameProblem(name) == null) {
      _databaseName.text = name;
    }
    final group = _group;
    for (final (i, service) in code.services.indexed) {
      final member = group?.members
          .where((m) => m.service == service.name)
          .firstOrNull;
      _services[i]
        ..isBuilt = true
        ..usesDatabase = service.database != null
        ..usesRedis = service.needsRedis
        ..port.text = ''
        ..image.text = member?.image ?? ''
        ..serverPort.text = member?.port == null ? '' : '${member!.port}';
    }
  }

  /// The one on the server that would be updated.
  StackGroup? get _group => ref
      .read(_provider)
      .groups
      .where((group) => group.name == _name.text.trim())
      .firstOrNull;

  void _toImages() {
    if (!_isValid()) return;
    final code = ref.read(_provider).code!;
    for (final (i, service) in code.services.indexed) {
      final port = exposedPort(_services[i].dockerfile.text) ?? service.port;
      if (port != null) _services[i].port.text = '$port';
    }
    _open(_imagePage);
  }

  /// Gives each service its own repository, where a saved login belongs.
  void _startImages(SavedConnection login) => setState(() {
        final registry = login.registry!;
        for (final input in _services) {
          input.image.text = [
            if (registry != dockerHub) registry,
            if (login.namespace.isNotEmpty) login.namespace,
            input.name.text.trim(),
          ].join('/');
        }
      });

  void _toRun() {
    if (!_isValid()) return;
    for (final input in _services) {
      input.image.text = cleanImage(input.image.text);
    }
    _registryLogin = _registry.currentState!.choice;
    _open(3);
  }

  /// What the fields say. Those without an image yet show a placeholder.
  StackOrder _order() {
    final code = ref.read(_provider).code!;
    String orElse(TextEditingController field, String name) =>
        field.text.trim().isEmpty ? '<$name>' : field.text.trim();
    return StackOrder(
      name: orElse(_name, 'name'),
      source: (
        address: code.source.address,
        branch: code.branch,
        folder: '',
      ),
      commit: code.commit,
      database: _database,
      databaseName: orElse(_databaseName, 'database'),
      databasePassword: _databasePassword.text.trim(),
      isPublic: _isPublic,
      isTested: _isTested,
      isDeployed: _isDeployed,
      services: [
        for (final (i, service) in code.services.indexed)
          StackService(
            name: service.name,
            folder: service.folder,
            image: orElse(_services[i].image, 'image'),
            version: orElse(_services[i].version, 'version'),
            dockerfile: service.dockerfile == null
                ? _services[i].dockerfile.text
                : null,
            isBuilt: _services[i].isBuilt,
            port: int.tryParse(_services[i].port.text.trim()),
            serverPort: int.tryParse(_services[i].serverPort.text.trim()),
            isSpring: service.isSpring,
            usesDatabase: _database != null && _services[i].usesDatabase,
            usesRedis: _services[i].usesRedis,
            variables: service.variables,
            settings: settingLines(_services[i].settings.text),
          ),
      ],
    );
  }

  Future<bool?> _ask(String title, String text, String action,
          {Widget? extra}) =>
      showDialog<bool>(
        context: context,
        builder: (context) => Theme(
          data: filesTheme,
          child: AlertDialog(
            title: Text(title),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 12,
                children: [Text(text), ?extra],
              ),
            ),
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

  /// Asks before a group that is there gets replaced.
  Future<bool> _agreesToUpdate(String name) async {
    if (!ref.read(_provider).groups.any((group) => group.name == name)) {
      return true;
    }
    final agreed = await _ask(
        'Update $name on ${widget.server.name}?',
        'This group is already there. Its services get the new versions and '
            'stop for a moment. The data stays, and if something fails, the '
            'earlier versions come back.',
        'Update');
    return agreed == true && mounted;
  }

  Future<void> _start() async {
    if (!_isValid()) return;
    final order = _order();
    if (order.built.isEmpty && !order.isDeployed) {
      return setState(() => _error = 'There is nothing to do. Build a new '
          'version of a service, or deploy them.');
    }
    if (order.isDeployed && order.services.every((s) => s.serverPort == null)) {
      final agreed = await _ask(
          'Deploy without a server port?',
          'No service has one, so you can\'t open them in your browser. To '
              'open them, cancel and enter a server port for each, such as '
              '8087 and 8086.',
          'Deploy anyway');
      if (!mounted) return;
      if (agreed != true) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
        return;
      }
    }
    if (order.isDeployed && !await _agreesToUpdate(order.name)) return;
    final started =
        await _run('Starting...', () => _viewModel.run(order, _registryLogin));
    if (started) _open(_jobPage);
  }

  Future<void> _saveComposeFile() async {
    if (!_isValid()) return;
    final code = ref.read(_provider).code!;
    final confirmed = await _ask(
        'Save the Compose file to Git?',
        'This ${code.hasComposeFile ? 'replaces' : 'adds'} $composeFileName '
            'in ${repositoryName(code.source.address)}, branch '
            '${code.branch}, as a new commit in your name. Everyone who uses '
            'the repository gets it.',
        code.hasComposeFile ? 'Replace' : 'Save');
    if (confirmed != true || !mounted) return;
    final saved = await _run('Saving the Compose file...',
        () => _viewModel.saveComposeFile(_order()));
    if (!mounted) return;
    if (!saved) return setState(() => _isFileError = true);
    _say('The Compose file is in Git now.');
  }

  /// Needs no token, as the user saves it in the browser.
  Future<void> _addAtGitHub(String page) async {
    if (!_isValid()) return;
    await Clipboard.setData(
        ClipboardData(text: _viewModel.fileForGit(_order())));
    final opened = await ref.read(openInBrowserProvider)(page);
    if (!mounted) return;
    setState(() {
      _addedAtGitHub = opened;
      _isFileError = !opened;
      _error = opened
          ? null
          : 'The browser could not be opened. The file is copied. Open this '
              'page yourself and paste it there:\n$page';
    });
  }

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _deployPushed() async {
    final name = ref.read(_provider).job!.plan.name;
    if (!await _agreesToUpdate(name)) return;
    await _run('Starting...', _viewModel.deploy);
  }

  Future<void> _change(StackGroup group, GroupAction action) async {
    var deletesData = false;
    if (action != GroupAction.start) {
      final isStop = action == GroupAction.stop;
      final confirmed = await _ask(
        isStop ? 'Stop ${group.name}?' : 'Remove ${group.name}?',
        isStop
            ? 'All its services stop, so nobody can use them until you start '
                'them again.'
            : 'This stops and removes its containers. The images stay in your '
                'registry.',
        isStop ? 'Stop' : 'Remove',
        extra: isStop
            ? null
            : StatefulBuilder(
                builder: (context, setState) => CheckboxListTile(
                  value: deletesData,
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  title: const Text('Delete its data too'),
                  subtitle: const Text('The database and its password. This '
                      'can\'t be undone.'),
                  onChanged: (value) => setState(() => deletesData = value!),
                ),
              ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _busyGroup = group.name);
    String? problem;
    try {
      await _viewModel.control(group.name, action, deletesData: deletesData);
    } on SshException catch (e) {
      problem = e.message;
    }
    if (!mounted) return;
    setState(() => _busyGroup = null);
    if (problem != null) showErrorMessage(context, problem);
  }

  @override
  Widget build(BuildContext context) {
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
    ref.listen(_provider.select((s) => s.isWorking), (_, isWorking) {
      if (isWorking && _page != _jobPage) _open(_jobPage);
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
    final isConnected = state.status == ConnectionStatus.connected;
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
              if (!isConnected) _offline(state),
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
                if (_page == _codePage && state.groups.isNotEmpty)
                  StackGroups(
                    groups: state.groups,
                    busy: _busyGroup,
                    isEnabled: isConnected && _busy == null,
                    onAction: _change,
                    onShowDocker: _viewModel.showDocker,
                    host: widget.server.host,
                    onOpen: _openPage,
                  ),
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
                          _codePage => _servicesPage(),
                          1 => _checkPage(state.code!),
                          _imagePage => _imagesPage(),
                          3 => _runPage(state),
                          _ => _buildPage(state),
                        },
                        if (_page == 3)
                          // Follows what is typed.
                          ListenableBuilder(
                            listenable: Listenable.merge([
                              _databaseName,
                              for (final input in _services) ...[
                                input.port,
                                input.serverPort,
                                input.settings,
                              ],
                            ]),
                            builder: (_, _) => _preview(),
                          ),
                        if (_error case final error? when !_isFileError)
                          _errorBox(error),
                        for (final note in state.loginNotes)
                          Text(note,
                              style: const TextStyle(color: installerMuted)),
                        if (_page < _jobPage) _buttons(isConnected),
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

  Widget _offline(StackState state) {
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

  Widget _issue(StackIssue issue) {
    final (title, details, button, kind) = switch (issue) {
      StackIssue.rights => (
          'No right to build on this server',
          'This needs root, or a user with sudo without a password.',
          null,
          null
        ),
      StackIssue.dockerMissing => (
          'Docker is not installed',
          'Install it with the Package Installer, with the Docker Compose '
              'plugin ticked. Then come back.',
          'Open Package Installer',
          WorkKind.installer
        ),
      StackIssue.dockerStopped => (
          'Docker does not run',
          'Start the service "docker" in Services & Logs, then come back.',
          'Open Services & Logs',
          WorkKind.services
        ),
      StackIssue.gitMissing => (
          'Git is not installed',
          'It gets the code. Install it with the Package Installer, then come '
              'back.',
          'Open Package Installer',
          WorkKind.installer
        ),
      StackIssue.composeMissing => (
          'Docker Compose is not installed',
          'It starts several containers together. Run this in the terminal, '
              'then come back:\n'
              'Red Hat, Rocky, Fedora: sudo dnf install docker-compose-plugin\n'
              'Ubuntu, Debian: sudo apt install docker-compose-plugin',
          'Open Terminal',
          WorkKind.terminal
        ),
    };
    return InstallerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(title, style: installerTitle),
          SelectableText(details,
              style: const TextStyle(color: installerMuted, height: 1.5)),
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

  Widget _progress(StackState state) {
    bool canOpen(int page) =>
        page < _page &&
        _busy == null &&
        !state.isWorking &&
        (page == _codePage || state.code != null);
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

  Widget _subtitle(String text) =>
      Text(text, style: const TextStyle(fontWeight: FontWeight.w700));

  /// Groups what belongs to one service.
  Widget _serviceBox(String title, List<Widget> children) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: filesBorder),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [_subtitle(title), ...children],
        ),
      );

  Widget _buttons(bool isConnected) {
    final (label, action) = switch (_page) {
      _codePage => ('Check the code', _check),
      1 => ('Continue', _toImages),
      _imagePage => ('Continue', _toRun),
      _ => (
          [
            if (_services.any((s) => s.isBuilt)) 'Build and push',
            if (_isDeployed) 'deploy',
          ].join(', then ').replaceFirst(RegExp('^deploy'), 'Deploy'),
          _start
        ),
    };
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
          onPressed:
              _busy == null && _busyGroup == null && isConnected ? action : null,
          child: Text(label.isEmpty ? 'Start' : label),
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
    String? Function(String value) check, {
    String? hint,
    String? help,
    bool isSecret = false,
    int lines = 1,
  }) =>
      TextFormField(
        controller: controller,
        obscureText: isSecret,
        minLines: lines,
        maxLines: lines == 1 ? 1 : lines + 4,
        autocorrect: false,
        enableSuggestions: false,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          helperText: help,
          helperMaxLines: 3,
          errorMaxLines: 3,
        ),
        validator: (value) => check(value!.trim()),
      );

  Widget _checkbox(bool value, String title, String text,
          ValueChanged<bool> onChanged) =>
      Material(
        color: Colors.transparent,
        child: CheckboxListTile(
          value: value,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(title),
          subtitle: text.isEmpty ? null : Text(text),
          onChanged: (value) => setState(() => onChanged(value!)),
        ),
      );

  /// Whether another service has the same text in this field.
  bool _isTwice(
          String value, TextEditingController Function(_ServiceInput) field) =>
      value.isNotEmpty &&
      _services.where((s) => field(s).text.trim() == value).length > 1;

  List<Widget> _servicesPage() => [
        _heading('Which services belong together?',
            'They are built and run together on ${widget.server.name}.'),
        FieldPair(
          _field('Project name', _name, (value) => groupNameProblem(value),
              hint: 'shop', help: 'The services are kept under this name'),
          DropdownButtonFormField<int>(
            initialValue: _count,
            decoration:
                const InputDecoration(labelText: 'How many services?'),
            items: [
              for (var i = fewestServices; i <= mostServices; i++)
                DropdownMenuItem(value: i, child: Text('$i')),
            ],
            onChanged: (value) => _setCount(value!),
          ),
        ),
        for (final (i, input) in _services.indexed)
          FieldPair(
            _field(
                'Name of service ${i + 1}',
                input.name,
                (value) =>
                    serviceNameProblem(value) ??
                    (_isTwice(value, (s) => s.name)
                        ? 'Each service needs its own name'
                        : null),
                hint: i == 0 ? 'login-service' : 'registration-service'),
            _field('Folder of service ${i + 1} (optional)', input.folder,
                (value) => folderProblem(value),
                help: i == 0 ? 'Empty: we search it by the name' : null),
          ),
        const Text(
          'Only services with your own code. A database is added later, if '
          'they need one.',
          style: TextStyle(color: installerMuted, fontSize: 13),
        ),
        const Divider(height: 1),
        _subtitle('Where is the code?'),
        GitLoginFields(input: _gitLogin, onSaved: _useGitLogin),
        _field('Repository address', _address, (value) => addressProblem(value),
            hint: 'https://github.com/my-company/shop.git'),
        _field('Branch (optional)', _branch, (value) => branchProblem(value),
            help: 'Empty for the main one'),
      ];

  List<Widget> _checkPage(CheckedStack code) => [
        _heading(
            'What we found',
            '${repositoryName(code.source.address)}, branch ${code.branch}, '
                'commit ${code.commit.substring(0, 7)}'),
        CheckList(checks: [
          code.secrets.isEmpty
              ? (
                  result: CheckResult.good,
                  text: 'No passwords or keys found in the code'
                )
              : (
                  result: CheckResult.warning,
                  text: 'This looks like a password or key: '
                      '${code.secrets.join(', ')}. Everyone who gets the code '
                      'or the images can read it.'
                ),
        ]),
        for (final (i, service) in code.services.indexed)
          _serviceBox(service.name, [
            Text('Folder ${service.folder}',
                style: const TextStyle(color: installerMuted, fontSize: 13)),
            CheckList(checks: service.findings),
            TextFormField(
              key: ValueKey((i, service.dockerfile != null)),
              controller: _services[i].dockerfile,
              readOnly: service.dockerfile != null || _busy != null,
              minLines: 5,
              maxLines: 14,
              autocorrect: false,
              enableSuggestions: false,
              style: filesMono,
              decoration: InputDecoration(
                labelText: 'Dockerfile',
                helperText: service.dockerfile != null
                    ? 'From your repository. Change it there.'
                    : 'Used for this build. Add it to your repository to keep '
                        'it.',
                helperMaxLines: 2,
              ),
              validator: (value) => dockerfileProblem(value!),
            ),
          ]),
      ];

  List<Widget> _imagesPage() {
    final image = cleanImage(_services.first.image.text);
    final registry = image.isEmpty ? null : registryOf(image);
    return [
      _heading(
          'Where should the images go?',
          'Each service needs its own repository. At Quay, create these '
              '$_count first and give your robot account Write permission on '
              'each.'),
      RegistryLoginPicker(
        key: _registry,
        registry: registry,
        namespace: namespaceOf(image),
        allowsNone: false,
        onSavedLogin: _startImages,
      ),
      for (final input in _services)
        _serviceBox(input.name.text.trim(), [
          TextFormField(
            controller: input.image,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
              labelText: 'Repository of ${input.name.text.trim()}',
              hintText: 'quay.io/my-company/${input.name.text.trim()}',
              errorMaxLines: 3,
            ),
            onChanged: (_) => setState(() {}),
            validator: (value) {
              final image = cleanImage(value!);
              return imageProblem(value.trim()) ??
                  (namespaceOf(image).isEmpty
                      ? 'Enter your organisation too, such as '
                          'quay.io/my-company/shop'
                      : registryOf(image) != registry
                          ? 'All images must go to the same registry'
                          : _services
                                      .where((s) =>
                                          cleanImage(s.image.text) == image)
                                      .length >
                                  1
                              ? 'Each service needs its own repository'
                              : null);
            },
          ),
          _field('Version of ${input.name.text.trim()}', input.version,
              (value) => versionProblem(value)),
          _checkbox(
            input.isBuilt,
            'Build a new version',
            input.isBuilt
                ? 'The version must not be in the registry yet.'
                : 'This version is taken from the registry as it is.',
            (value) => input.isBuilt = value,
          ),
        ]),
    ];
  }

  List<Widget> _runPage(StackState state) {
    final hasDatabase = _database != null;
    return [
      _heading(
          'How should they run?',
          'We have filled in what we found in the code. '
              '${_group == null ? '' : 'This updates ${_group!.name}, which is already on ${widget.server.name}.'}'),
      DropdownButtonFormField<StackDatabase?>(
        initialValue: _database,
        decoration: const InputDecoration(
          labelText: 'Database',
          helperText: 'Runs next to your services. Only they can reach it.',
          helperMaxLines: 2,
        ),
        items: [
          const DropdownMenuItem(child: Text('None')),
          for (final database in StackDatabase.values)
            DropdownMenuItem(value: database, child: Text(database.label)),
        ],
        onChanged: (value) => setState(() {
          _database = value;
          if (value != null && !_services.any((s) => s.usesDatabase)) {
            for (final input in _services) {
              input.usesDatabase = true;
            }
          }
        }),
      ),
      if (hasDatabase)
        FieldPair(
          _field('Database name', _databaseName,
              (value) => databaseNameProblem(value)),
          _field('Database password (optional)', _databasePassword,
              (value) => databasePasswordProblem(value),
              isSecret: true,
              help: 'Empty: the server creates one. An existing database '
                  'keeps its own.'),
        ),
      for (final (i, input) in _services.indexed)
        _serviceBox(input.name.text.trim(), [
          FieldPair(
            _field(
                'Server port of ${input.name.text.trim()}',
                input.serverPort,
                (value) => value.isEmpty
                    ? null
                    : portProblem(value) ??
                        (_isTwice(value, (s) => s.serverPort)
                            ? 'Each service needs its own port'
                            : null),
                hint: '${8086 + i}',
                help: 'For the browser. Empty if only the other services use '
                    'it.'),
            _field(
                'Container port of ${input.name.text.trim()}',
                input.port,
                (value) => value.isEmpty
                    ? input.serverPort.text.trim().isEmpty
                        ? null
                        : 'Needed for the server port'
                    : portProblem(value),
                help: 'Where it listens. Corrected if it uses another one.'),
          ),
          if (hasDatabase)
            _checkbox(input.usesDatabase, 'Uses the database', '',
                (value) => input.usesDatabase = value),
          if (state.code!.services[i].needsRedis)
            _checkbox(input.usesRedis, 'Uses Redis', 'Added to the group.',
                (value) => input.usesRedis = value),
          _field('Settings of ${input.name.text.trim()} (optional)',
              input.settings, _checkSettings,
              lines: 2,
              hint: 'MAIL_HOST=smtp.example.com',
              help: 'One NAME=value per line. Empty keeps those that are on '
                  'the server.'),
        ]),
      _checkbox(
          _isPublic,
          'Other computers can reach the server ports',
          'Needed to open them in your browser. The ports must also be open '
              'in the cloud, such as in the AWS security group.',
          (value) => _isPublic = value),
      _checkbox(
          _isTested,
          'Test them together before pushing',
          'Starts all of them once with an empty database, and checks that '
              'they answer.',
          (value) => _isTested = value),
      _checkbox(
          _isDeployed,
          'Deploy them after pushing',
          'Starts the group on ${widget.server.name}. Otherwise you are asked '
              'once they are pushed.',
          (value) => _isDeployed = value),
    ];
  }

  String? _checkSettings(String value) =>
      settingsProblem(value) ??
      // The file has each value in such quotes.
      (value.contains("'") ? 'The character \' is not possible here' : null);

  Widget _preview() {
    final username = switch (_registryLogin) {
      SavedLogin(:final login) => login.username,
      TypedLogin(:final username) => username,
      NoLogin() => '<username>',
    };
    final (:file, :steps, :commands) =
        _viewModel.explain(_order(), username);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        const Divider(height: 1),
        Row(
          children: [
            Expanded(child: _subtitle('Compose file, written for you')),
            TextButton.icon(
              icon: const Icon(Icons.copy_rounded, size: 17),
              label: const Text('Copy'),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: file));
                if (mounted) _say('The file is copied.');
              },
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            border: Border.all(color: filesBorder),
            borderRadius: BorderRadius.circular(9),
          ),
          child: SelectableText(file, style: filesMono),
        ),
        ..._gitOptions(),
        const Text(
          'It follows the fields above. Passwords are never part of it; they '
          'are kept in a file on the server that only root can read.',
          style: TextStyle(color: installerMuted, fontSize: 13, height: 1.4),
        ),
        CommandView(
          title: 'Commands that will run',
          steps: steps,
          step: -1,
          outcome: JobOutcome.running,
          commands: commands,
        ),
      ],
    );
  }

  /// Ways to keep the Compose file in the repository.
  List<Widget> _gitOptions() {
    final code = ref.read(_provider).code!;
    final page = gitHubFilePage(
        (address: code.source.address, branch: code.branch, folder: ''),
        code.branch,
        composeFileName,
        exists: code.hasComposeFile);
    final isConnected =
        ref.read(_provider).status == ConnectionStatus.connected;
    return [
      Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          if (page != null)
            OutlinedButton.icon(
              onPressed: _busy == null ? () => _addAtGitHub(page) : null,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: Text(code.hasComposeFile
                  ? 'Copy and change at GitHub'
                  : 'Copy and add at GitHub'),
            ),
          OutlinedButton.icon(
            onPressed: _busy == null && isConnected && _viewModel.canSaveToGit
                ? _saveComposeFile
                : null,
            icon: const Icon(Icons.save_outlined, size: 18),
            label: const Text('Save it to Git'),
          ),
        ],
      ),
      if (_error case final error? when _isFileError) _errorBox(error),
      if (_addedAtGitHub)
        _box(
          const Color(0xFFEFF6FF),
          Text(
            'The Compose file is copied. On the page in your browser:\n'
            '1. Sign in if asked, click into the large '
            '${code.hasComposeFile ? 'field, select everything' : 'empty field'} '
            'and paste.\n'
            '2. Press Commit changes, and choose to create a new branch and '
            'start a pull request.\n'
            '3. Merge it once the build is done. If you merge it before, '
            'check the code again.\n'
            'You don\'t have to wait: the build uses this file anyway.',
            style: const TextStyle(height: 1.4),
          ),
        ),
      if (!_viewModel.canSaveToGit)
        const Text(
            'Saving to Git needs a login. Choose one on the page Services.',
            style: TextStyle(color: installerMuted, fontSize: 13)),
    ];
  }

  List<Widget> _buildPage(StackState state) {
    final job = state.job!;
    final StackJob(:plan, :outcome) = job;
    final isConnected = state.status == ConnectionStatus.connected;
    final isRunning = outcome == JobOutcome.running;
    return [
      _heading(
          switch (outcome) {
            JobOutcome.running =>
              '${plan.isBuilt ? 'Building' : 'Deploying'} ${plan.name}',
            JobOutcome.succeeded => plan.isDeployed
                ? '${plan.name} runs'
                : '${plan.name} is built and pushed',
            JobOutcome.failed =>
              '${plan.name} was not ${plan.isDeployed ? 'deployed' : 'pushed'}',
          },
          'On ${widget.server.name}'),
      JobStepsWithCommands(
        steps: plan.steps,
        step: job.step,
        outcome: outcome,
        commands: job.commands,
      ),
      if (job.message case final message?)
        _errorBox(message),
      if (job.answers.isNotEmpty)
        CheckList(checks: [
          for (final MapEntry(key: service, value: code) in job.answers.entries)
            (
              result: code >= 500 ? CheckResult.warning : CheckResult.good,
              text: '$service ${code >= 500 ? 'runs, but answers with an error' : 'answers'} (HTTP $code)',
            ),
        ]),
      if (outcome == JobOutcome.succeeded && plan.isDeployed) _places(state),
      if (state.asksToDeploy)
        _box(
          const Color(0xFFEFF6FF),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: [
              _subtitle('Do you want to deploy them on ${widget.server.name} '
                  'now?'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  FilledButton(
                    onPressed: isConnected && _busy == null ? _deployPushed : null,
                    child: const Text('Yes, deploy'),
                  ),
                  OutlinedButton(
                    onPressed: _viewModel.skipDeploying,
                    child: const Text('Not now'),
                  ),
                ],
              ),
            ],
          ),
        ),
      if (isRunning)
        Text(
          isConnected
              ? 'This runs on the server and can take some minutes. You can '
                  'use other screens meanwhile.'
              : 'Reconnect to see how it went.',
          style: const TextStyle(color: installerMuted, fontSize: 13),
        ),
      ServerOutput(lines: job.lines),
      if (!isRunning)
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (outcome == JobOutcome.succeeded && plan.isDeployed)
              FilledButton(
                onPressed: _viewModel.showDocker,
                child: const Text('Show them in Docker'),
              ),
            if (outcome == JobOutcome.failed && state.code != null) ...[
              if (job.versionExists)
                FilledButton(
                  onPressed: () => _open(_imagePage),
                  child: const Text('Change the versions'),
                )
              else if (job.needsLogin)
                OutlinedButton(
                  onPressed: _toImagesAgain,
                  child: const Text('Change the login'),
                ),
            ],
            if (outcome == JobOutcome.failed && job.canRetry)
              FilledButton(
                onPressed: isConnected && _busy == null
                    ? () => _run('Starting...', _viewModel.retry)
                    : null,
                child: const Text('Try again'),
              ),
            OutlinedButton(
              onPressed: () {
                if (outcome == JobOutcome.succeeded) {
                  for (final input in _services) {
                    input.isBuilt = true;
                  }
                }
                _toImagesAgain();
                _open(_codePage);
              },
              child: Text(outcome == JobOutcome.succeeded
                  ? 'Build new versions'
                  : 'Check the code again'),
            ),
          ],
        ),
    ];
  }

  /// What was pushed before the failure need not be built again.
  void _toImagesAgain() {
    final isFailed = ref.read(_provider).job?.outcome == JobOutcome.failed;
    for (final input in _services) {
      if (isFailed && _viewModel.pushed.contains(input.name.text.trim())) {
        input.isBuilt = false;
      }
    }
    _open(_imagePage);
  }

  Future<void> _openPage(String address) async {
    final opened = await ref.read(openInBrowserProvider)(address);
    if (!opened && mounted) {
      showErrorMessage(context, 'The browser could not be opened.');
    }
  }

  /// Puts the running group on server ports, without building it again.
  void _addPorts() {
    for (final input in _services) {
      input.isBuilt = false;
    }
    _isDeployed = true;
    _open(3);
  }

  /// Where the services of the deployed group are.
  Widget _places(StackState state) {
    final job = state.job!;
    final found = {
      for (final (:service, :address) in job.addresses) service: address,
    };
    final group = state.groups
        .where((group) => group.name == job.plan.name)
        .firstOrNull;
    final services = {
      ...found.keys,
      ...job.answers.keys,
      ...?group?.members.map((member) => member.service),
    };
    final isReachable =
        found.values.any((address) => !address.contains('127.0.0.1'));
    return _box(
      const Color(0xFFF0FDF4),
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          _subtitle('Deployed on ${widget.server.name}'),
          for (final service in services)
            if (found[service] case final address?)
              Row(
                spacing: 10,
                children: [
                  Expanded(child: PathLine(title: service, path: address)),
                  if (!address.contains('127.0.0.1'))
                    FilledButton(
                      onPressed: () => _openPage(address),
                      child: const Text('Open'),
                    ),
                ],
              )
            else
              Text(service == databaseService || service == redisService
                  ? '$service: only for your services'
                  : '$service: has no server port'),
          Text(
            found.isEmpty
                ? 'They run, but without a server port your browser can\'t '
                    'reach them.'
                : isReachable
                    ? 'If one does not open, allow its port in your cloud too. '
                        'At AWS, that is the security group of the server.'
                    : 'Only the server itself can reach them.',
            style: const TextStyle(color: installerMuted, fontSize: 13),
          ),
          if (found.isEmpty && state.code != null)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: _addPorts,
                child: const Text('Enter server ports'),
              ),
            ),
          PathLine(title: 'Folder', path: '${StackViewModel.groupsFolder}/${job.plan.name}'),
        ],
      ),
    );
  }

  Widget _errorBox(String text) => _box(
        const Color(0xFFFEF2F2),
        SelectableText(text,
            style: const TextStyle(color: filesRed, height: 1.4)),
      );

  Widget _box(Color color, Widget child) => Container(
        padding: const EdgeInsets.all(12),
        decoration:
            BoxDecoration(color: color, borderRadius: BorderRadius.circular(9)),
        child: child,
      );
}
