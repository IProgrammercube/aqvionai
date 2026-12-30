import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';

/// Chooses a server and which connections its Jenkins gets.
class ConfigureJenkins extends ConsumerStatefulWidget {
  const ConfigureJenkins({super.key, required this.onEdit});

  final ValueChanged<ConnectionKind> onEdit;

  @override
  ConsumerState<ConfigureJenkins> createState() => _ConfigureJenkinsState();
}

class _ConfigureJenkinsState extends ConsumerState<ConfigureJenkins> {
  final _leftOut = <ConnectionKind>{};
  int? _serverId;
  String? _error;

  void _configure(List<ConnectionKind> chosen, String? server) {
    setState(() => _error = server == null
        ? "Choose a server first"
        : chosen.isEmpty
            ? "Add and choose at least one connection first"
            : null);
    if (_error != null) return;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text("This is only a preview"),
        content: SingleChildScrollView(
          child: Text(
            "Nothing was sent to $server. Its Jenkins would get:\n\n"
            "${[for (final kind in chosen) "•  ${kind.label}: "
                "${kind.forJenkins}"].join("\n")}",
            style: const TextStyle(color: serversText, height: 1.5),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(connectionsViewModelProvider).value ?? const {};
    final servers = ref.watch(serverListViewModelProvider);
    final names = {
      for (final server in servers.value ?? const [])
        if (server.id case final int id) id: server.name as String,
    };
    final chosen = [
      for (final kind in ConnectionKind.values)
        if (saved.containsKey(kind) && !_leftOut.contains(kind)) kind,
    ];
    return BillingPanel(
      title: "Configure Jenkins",
      children: [
        const Text("Uses the connections you have added. Nothing is typed "
            "twice.",
            style: TextStyle(color: serversMutedText)),
        if (servers.hasError)
          BillingLoadError(servers.error!,
              onRetry: () => ref.invalidate(serverListViewModelProvider))
        else if (servers.hasValue && names.isEmpty)
          const Text("Add a server first, under Server Management.",
              style: TextStyle(color: serversMutedText))
        else
          DropdownButtonFormField<int>(
            initialValue: _serverId,
            isExpanded: true,
            decoration: const InputDecoration(labelText: "Server"),
            items: [
              for (final MapEntry(:key, :value) in names.entries)
                DropdownMenuItem(
                    value: key,
                    child: Text(value, overflow: TextOverflow.ellipsis)),
            ],
            onChanged: (id) => setState(() {
              _serverId = id;
              _error = null;
            }),
          ),
        Material(
          color: Colors.transparent,
          child: Column(children: [
            for (final kind in ConnectionKind.values)
              CheckboxListTile(
                value: chosen.contains(kind),
                onChanged: saved.containsKey(kind)
                    ? (value) => setState(() {
                          _error = null;
                          value! ? _leftOut.remove(kind) : _leftOut.add(kind);
                        })
                    : null,
                controlAffinity: ListTileControlAffinity.leading,
                contentPadding: EdgeInsets.zero,
                title: Text(kind.label,
                    style: const TextStyle(
                        color: serversText, fontWeight: FontWeight.w600)),
                subtitle: Text(
                    saved.containsKey(kind) ? kind.forJenkins : "Not added yet",
                    style: const TextStyle(
                        color: serversMutedText, fontSize: 13)),
                secondary: TextButton(
                  onPressed: () => widget.onEdit(kind),
                  child: Text(saved.containsKey(kind) ? "Edit" : "Add"),
                ),
              ),
          ]),
        ),
        if (_error case final error?)
          Text(error,
              style: TextStyle(color: serversTheme.colorScheme.error)),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton(
            onPressed: () => _configure(chosen, names[_serverId]),
            child: const Text("Configure Jenkins"),
          ),
        ),
      ],
    );
  }
}
