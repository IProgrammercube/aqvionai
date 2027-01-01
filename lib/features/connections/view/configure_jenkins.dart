import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/core/ssh/connection_status.dart';
import 'package:aqvionai/core/ssh/ssh_service.dart';
import 'package:aqvionai/core/widgets/connection_widgets.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';
import 'package:aqvionai/features/installer/view/job_progress.dart';
import 'package:aqvionai/features/installer/view_model/installer_view_model.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/server_connecting_view.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';

/// Chooses a server and which connections its Jenkins gets, and sets it up.
class ConfigureJenkins extends ConsumerStatefulWidget {
  const ConfigureJenkins({super.key, required this.onEdit});

  /// Opens the form of a login, or of a new one.
  final void Function(ConnectionKind kind, SavedConnection? login) onEdit;

  @override
  ConsumerState<ConfigureJenkins> createState() => _ConfigureJenkinsState();
}

class _ConfigureJenkinsState extends ConsumerState<ConfigureJenkins> {
  /// The logins that Jenkins does not get, by their number.
  final _leftOut = <int>{};
  int? _serverId;
  String? _error;

  /// The server of the current or last setup, and what it gets.
  SavedServer? _server;
  List<SavedConnection> _chosen = const [];

  /// Whether only the password of the Jenkins user is to change.
  bool _isPasswordOnly = false;

  /// Waits for the check of the server, after which the user is asked.
  bool _isWaiting = false;

  /// Whether the question is open or the setup is being sent.
  bool _isStarting = false;

  /// Negative, as the tabs of the Package Installer count up from zero.
  NotifierProvider<InstallerViewModel, InstallerState> _provider(
          SavedServer server) =>
      installerViewModelProvider(-1 - server.id!);

  Future<void> _start(List<SavedConnection> chosen, SavedServer? server,
      {bool isPasswordOnly = false}) async {
    final hasUser = ref
            .read(connectionsViewModelProvider)
            .value
            ?.jenkinsUser !=
        null;
    setState(() => _error = server == null
        ? "Choose a server first"
        : isPasswordOnly && !hasUser
            ? "Add the Jenkins user first"
            : !isPasswordOnly && chosen.isEmpty
                ? "Add and choose at least one connection first"
                : null);
    if (_error != null) return;
    setState(() {
      _server = server;
      _chosen = chosen;
      _isPasswordOnly = isPasswordOnly;
      _isWaiting = true;
    });
    // Its provider is kept once this widget watches it.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final viewModel = ref.read(_provider(server!).notifier);
    // Reads the server again if it is still connected.
    ref.read(_provider(server)).status == ConnectionStatus.connected
        ? await viewModel.check()
        : await viewModel.start(server);
    if (mounted) _continue(ref.read(_provider(server)));
  }

  /// Asks the user once the server has been checked.
  Future<void> _continue(InstallerState state) async {
    final info = state.info;
    if (!_isWaiting || state.isChecking) return;
    if (state.problem case final problem?) return _stop(problem);
    if (info == null || state.status != ConnectionStatus.connected) return;
    final server = _server!;
    if (state.job?.isRunning ?? false) {
      return _stop("Something is still running on this server. Wait until it "
          "has ended.");
    }
    if (!info.installed.containsKey(ServerPackage.jenkins)) {
      return _stop("Jenkins is not installed on ${server.name}. Install it in "
          "the Package Installer first.");
    }
    if (info.family == null || !info.isAllowed) {
      return _stop("${info.user} needs sudo without a password on "
          "${server.name} to change Jenkins.");
    }
    setState(() {
      _isWaiting = false;
      _isStarting = true;
    });
    final problem =
        _isPasswordOnly ? await _updatePassword(server) : await _setUp(server);
    if (!mounted) return;
    setState(() {
      _isStarting = false;
      _error = problem;
    });
  }

  /// Returns what went wrong before the server started.
  Future<String?> _setUp(SavedServer server) async {
    final password = createStrongPassword();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ConfirmDialog(
        serverName: server.name,
        chosen: _chosen,
        password: password,
      ),
    );
    if (confirmed != true || !mounted) return null;
    return _try(() async {
      final setup = await ref
          .read(connectionsViewModelProvider.notifier)
          .jenkinsSetup(server.host, _chosen, password);
      if (!mounted) return;
      await ref.read(_provider(server).notifier).configureJenkins(setup);
    });
  }

  /// Returns what went wrong before the server started.
  Future<String?> _updatePassword(SavedServer server) async {
    final user = ref
        .read(connectionsViewModelProvider)
        .value
        ?.jenkinsUser;
    if (user == null) return "Add the Jenkins user first";
    final name = user.details['username']!;
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PasswordDialog(
          serverName: server.name, username: name, isSaved: user.hasSecret),
    );
    if (password == null || !mounted) return null;
    return _try(() async {
      // Else the next setup would bring the earlier password back.
      if (user.hasSecret) {
        await ref
            .read(connectionsViewModelProvider.notifier)
            .save(user.kind, user.id, user.name, user.details, password);
        if (!mounted) return;
      }
      await ref
          .read(_provider(server).notifier)
          .updateJenkinsPassword(server.host, name, password);
    });
  }

  Future<String?> _try(Future<void> Function() action) async {
    try {
      await action();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } on SshException catch (e) {
      return e.message;
    }
  }

  void _stop(String message) => setState(() {
        _isWaiting = false;
        _error = message;
      });

  Future<void> _askAboutChangedIdentity(String fingerprint) async {
    final server = _server!;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (_) => Theme(
        data: filesTheme,
        child:
            ChangedIdentityDialog(host: server.host, fingerprint: fingerprint),
      ),
    );
    if (accepted == true && mounted) {
      await ref
          .read(_provider(server).notifier)
          .connect(trustedFingerprint: fingerprint);
    }
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(connectionsViewModelProvider).value ?? const [];
    final list = ref.watch(serverListViewModelProvider);
    final servers = {
      for (final server in list.value ?? const <SavedServer>[])
        if (server.id case final int id) id: server,
    };
    final chosen = [
      for (final kind in ConnectionKind.values)
        for (final login in saved.ofKind(kind))
          if (!_leftOut.contains(login.id)) login,
    ];
    final current = _server;
    final state = current == null ? null : ref.watch(_provider(current));
    if (current != null) {
      ref.listen(_provider(current), (previous, next) {
        final fingerprint = next.changedFingerprint;
        if (fingerprint != null &&
            fingerprint != previous?.changedFingerprint) {
          _askAboutChangedIdentity(fingerprint);
        }
        _continue(next);
      });
    }
    final isBusy = _isStarting ||
        (_isWaiting && state?.status != ConnectionStatus.disconnected) ||
        (state?.job?.isRunning ?? false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 18,
      children: [
        BillingPanel(
          title: "Configure Jenkins",
          children: [
            const Text("Uses the connections you have added. Nothing is typed "
                "twice.",
                style: TextStyle(color: serversMutedText)),
            if (list.hasError)
              BillingLoadError(list.error!,
                  onRetry: () => ref.invalidate(serverListViewModelProvider))
            else if (list.hasValue && servers.isEmpty)
              const Text("Add a server first, under Server Management.",
                  style: TextStyle(color: serversMutedText))
            else
              DropdownButtonFormField<int>(
                initialValue: _serverId,
                isExpanded: true,
                decoration: const InputDecoration(labelText: "Server"),
                items: [
                  for (final MapEntry(:key, :value) in servers.entries)
                    DropdownMenuItem(
                        value: key,
                        child:
                            Text(value.name, overflow: TextOverflow.ellipsis)),
                ],
                onChanged: isBusy
                    ? null
                    : (id) => setState(() {
                          _serverId = id;
                          _error = null;
                          _isWaiting = false;
                        }),
              ),
            Material(
              color: Colors.transparent,
              child: Column(children: [
                for (final (kind, login) in [
                  for (final kind in ConnectionKind.values)
                    if (saved.ofKind(kind) case final logins
                        when logins.isNotEmpty)
                      for (final login in logins) (kind, login)
                    else
                      (kind, null),
                ])
                  CheckboxListTile(
                    value: chosen.contains(login),
                    onChanged: login != null && !isBusy
                        ? (value) => setState(() {
                              _error = null;
                              value!
                                  ? _leftOut.remove(login.id)
                                  : _leftOut.add(login.id);
                            })
                        : null,
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(_title(kind, login),
                        style: const TextStyle(
                            color: serversText, fontWeight: FontWeight.w600)),
                    subtitle: Text(
                        login == null
                            ? "Not added yet"
                            : kind == ConnectionKind.jenkins
                                ? kind.forJenkins
                                : "${kind.forJenkins}. In Jenkins: "
                                    "${saved.jenkinsId(login)}",
                        style: const TextStyle(
                            color: serversMutedText, fontSize: 13)),
                    secondary: TextButton(
                      onPressed: () => widget.onEdit(kind, login),
                      child: Text(login == null ? "Add" : "Edit"),
                    ),
                  ),
              ]),
            ),
            if (_error case final error?)
              Text(error,
                  style: TextStyle(color: serversTheme.colorScheme.error)),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                FilledButton(
                  onPressed: isBusy
                      ? null
                      : () => _start(chosen, servers[_serverId]),
                  child: const Text("Configure Jenkins"),
                ),
                OutlinedButton.icon(
                  onPressed: isBusy
                      ? null
                      : () => _start(chosen, servers[_serverId],
                          isPasswordOnly: true),
                  icon: const Icon(Icons.key_rounded, size: 18),
                  label: const Text("Update password"),
                ),
              ],
            ),
          ],
        ),
        if (current != null && state != null)
          Theme(data: filesTheme, child: _progress(current, state)),
      ],
    );
  }

  Widget _progress(SavedServer server, InstallerState state) {
    final viewModel = ref.read(_provider(server).notifier);
    final isConnected = state.status == ConnectionStatus.connected;
    if (state.job case final job?) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          JobProgress(
            key: ValueKey(job.plan),
            job: job,
            isConnected: isConnected,
            host: server.host,
          ),
          if (!isConnected && job.isRunning)
            Align(
              alignment: Alignment.centerLeft,
              child: FilledButton(
                onPressed: state.status == ConnectionStatus.disconnected
                    ? viewModel.connect
                    : null,
                child: const Text("Reconnect"),
              ),
            ),
        ],
      );
    }
    if (!_isWaiting) return const SizedBox.shrink();
    if (!isConnected) {
      return ServerConnectingView(
        serverName: server.name,
        status: state.status,
        notice: state.notice,
        needsKey: state.needsKey,
        onChooseKey: viewModel.pickKeyFile,
        onConnect: viewModel.connect,
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 14,
      children: [
        const CircularProgressIndicator(),
        Flexible(child: Text("Checking ${server.name}...")),
      ],
    );
  }
}

/// Names the kind too, unless the login is called like it.
String _title(ConnectionKind kind, SavedConnection? login) =>
    login == null || login.name == kind.label
        ? kind.label
        : "${kind.label}: ${login.name}";

/// Says what will happen, and shows a new password while it can be copied.
class _ConfirmDialog extends StatelessWidget {
  const _ConfirmDialog({
    required this.serverName,
    required this.chosen,
    required this.password,
  });

  final String serverName;
  final List<SavedConnection> chosen;
  final String password;

  @override
  Widget build(BuildContext context) {
    final user = chosen.jenkinsUser;
    final code = chosen.ofKind(ConnectionKind.git);
    return AlertDialog(
      backgroundColor: Colors.white,
      title: Text("Set up Jenkins on $serverName?"),
      content: SizedBox(
        width: 460,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              Text(
                "It gets:\n${[
                  for (final login in chosen)
                    "•  ${_title(login.kind, login)}: ${login.kind.forJenkins}",
                ].join("\n")}${code.length > 1 ? "\n\nThe first job uses "
                    "${code.first.name}." : ""}",
                style: const TextStyle(color: serversText, height: 1.5),
              ),
              const Text(
                "Jenkins restarts twice, which stops builds that are running. "
                "Users, jobs and plugins that are already there stay. Whoever "
                "manages this Jenkins can use the logins it gets.",
                style: TextStyle(color: serversMutedText, height: 1.5),
              ),
              if (user != null && !user.hasSecret)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF3C7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 6,
                    children: [
                      Text("Password for ${user.details['username']}. Save it "
                          "now, as it is not shown again:",
                          style: const TextStyle(color: Color(0xFF92400E))),
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(password,
                                style: filesMono.copyWith(
                                    color: serversText,
                                    fontWeight: FontWeight.w700)),
                          ),
                          IconButton(
                            tooltip: "Copy the password",
                            icon: const Icon(Icons.copy_rounded, size: 19),
                            onPressed: () => Clipboard.setData(
                                ClipboardData(text: password)),
                          ),
                        ],
                      ),
                      const Text("If Jenkins already has this user, the "
                          "earlier password stays.",
                          style: TextStyle(
                              color: Color(0xFF92400E), fontSize: 13)),
                    ],
                  ),
                ),
              if (user == null)
                const Text(
                  "Without the Jenkins user, a new Jenkins still asks for its "
                  "first password.",
                  style: TextStyle(color: serversMutedText, height: 1.5),
                ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text("Cancel"),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text("Set up Jenkins"),
        ),
      ],
    );
  }
}

/// Asks for the new password of the Jenkins user. A strong one is filled in.
class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({
    required this.serverName,
    required this.username,
    required this.isSaved,
  });

  final String serverName;
  final String username;

  /// Whether the backend has a password of this user, which changes too.
  final bool isSaved;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController(text: createStrongPassword());

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text("New password for ${widget.username}"),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Form(
              key: _form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 14,
                children: [
                  const Text(
                    "Use this strong password or type your own. Save it now, "
                    "as it is not shown again.",
                    style: TextStyle(color: serversText, height: 1.5),
                  ),
                  TextFormField(
                    controller: _password,
                    autocorrect: false,
                    enableSuggestions: false,
                    style: filesMono.copyWith(color: serversText),
                    decoration: InputDecoration(
                      labelText: "New password",
                      suffixIcon: IconButton(
                        tooltip: "Copy the password",
                        icon: const Icon(Icons.copy_rounded, size: 19),
                        onPressed: () => Clipboard.setData(
                            ClipboardData(text: _password.text)),
                      ),
                    ),
                    validator: (value) => value!.length < 8
                        ? "Use at least 8 characters"
                        : value.trim() != value
                            ? "Must not start or end with a space"
                            : null,
                  ),
                  Text(
                    "Jenkins on ${widget.serverName} restarts once, which "
                    "stops builds that are running. Whoever is signed in as "
                    "${widget.username} must sign in again."
                    "${widget.isSaved ? " The password saved in this app "
                        "changes too." : ""}",
                    style:
                        const TextStyle(color: serversMutedText, height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              if (_form.currentState!.validate()) {
                Navigator.pop(context, _password.text);
              }
            },
            child: const Text("Update"),
          ),
        ],
      );
}
