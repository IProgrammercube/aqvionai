import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Adds, changes, tests or removes one connection. Show it only once the saved
/// connections are loaded.
class ConnectionForm extends ConsumerStatefulWidget {
  const ConnectionForm(this.kind, {super.key});

  final ConnectionKind kind;

  @override
  ConsumerState<ConnectionForm> createState() => _ConnectionFormState();
}

class _ConnectionFormState extends ConsumerState<ConnectionForm> {
  final _formKey = GlobalKey<FormState>();
  final _secret = TextEditingController();
  late final Map<String, TextEditingController> _values;
  bool _isBusy = false;
  ConnectionTest? _result;

  ConnectionKind get _kind => widget.kind;

  SavedConnection? get _saved =>
      ref.read(connectionsViewModelProvider).value?[_kind];

  Map<String, String> get _details => {
        for (final MapEntry(:key, :value) in _values.entries)
          key: value.text.trim(),
      };

  @override
  void initState() {
    super.initState();
    final saved = _saved?.details;
    _values = {
      for (final field in _kind.fields)
        field.key:
            TextEditingController(text: saved?[field.key] ?? field.initial),
    };
  }

  @override
  void dispose() {
    for (final controller in [_secret, ..._values.values]) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Runs one request at a time and shows how it ended.
  Future<void> _run(Future<ConnectionTest> Function() request) async {
    setState(() {
      _isBusy = true;
      _result = null;
    });
    ConnectionTest result;
    try {
      result = await request();
    } on ApiException catch (e) {
      result = ConnectionTest(ok: false, message: e.message);
    }
    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _result = result;
    });
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    _run(() async {
      await ref
          .read(connectionsViewModelProvider.notifier)
          .save(_kind, _details, _secret.text);
      if (mounted) _secret.clear();
      return ConnectionTest(ok: true, message: "${_kind.label} is saved.");
    });
  }

  void _test() {
    if (_kind != ConnectionKind.git) {
      setState(() => _result = const ConnectionTest(
          ok: false, message: "Testing works only for Git so far."));
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    _run(() => ref
        .read(connectionsViewModelProvider.notifier)
        .test(_kind, _details, _secret.text));
  }

  Future<void> _remove() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text("Remove ${_kind.label}?"),
        content: Text("Its details${_saved?.hasSecret ?? false
            ? " and the saved ${_kind.secret.toLowerCase()}"
            : ""} are deleted here. Nothing changes at the other side."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Remove", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await _run(() async {
      await ref.read(connectionsViewModelProvider.notifier).remove(_kind);
      if (mounted) {
        _secret.clear();
        for (final field in _kind.fields) {
          _values[field.key]!.text = field.initial;
        }
      }
      return ConnectionTest(ok: true, message: "${_kind.label} is removed.");
    });
  }

  Widget _field(ConnectionField field) {
    final controller = _values[field.key]!;
    final options = field.options;
    if (options != null) {
      return DropdownButtonFormField<String>(
        // Built anew when the value is reset.
        key: ValueKey(controller.text),
        initialValue: options.containsKey(controller.text)
            ? controller.text
            : field.initial,
        isExpanded: true,
        decoration: InputDecoration(labelText: field.label),
        items: [
          for (final MapEntry(:key, :value) in options.entries)
            DropdownMenuItem(value: key, child: Text(value)),
        ],
        onChanged: _isBusy
            ? null
            : (value) => setState(() {
                  controller.text = value!;
                  _result = null;
                }),
      );
    }
    return TextFormField(
      controller: controller,
      enabled: !_isBusy,
      autocorrect: false,
      textInputAction: TextInputAction.next,
      decoration:
          InputDecoration(labelText: field.label, hintText: field.hint),
      validator: (value) {
        final text = (value ?? "").trim();
        return text.isEmpty ? "Fill in this field" : field.check?.call(text);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(connectionsViewModelProvider).value?[_kind];
    final hasSavedSecret = saved?.hasSecret ?? false;
    final isJenkins = _kind == ConnectionKind.jenkins;
    final needsSecret = !isJenkins || _values["password"]!.text == ownPassword;
    return BillingPanel(
      title: isJenkins || saved != null ? _kind.label : "Add ${_kind.label}",
      children: [
        Text(_kind.description,
            style: const TextStyle(color: serversMutedText)),
        Form(
          key: _formKey,
          onChanged: () {
            if (_result != null && !_isBusy) setState(() => _result = null);
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              for (final field in _kind.fields) _field(field),
              if (needsSecret)
                TextFormField(
                  controller: _secret,
                  enabled: !_isBusy,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: _kind.secret,
                    helperText: hasSavedSecret
                        ? "One is saved. Leave this empty to keep it"
                        : "Stored encrypted, and never shown again",
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                  ),
                  validator: (value) =>
                      hasSavedSecret || (value ?? "").trim().isNotEmpty
                          ? null
                          : "Fill in this field",
                ),
            ],
          ),
        ),
        if (_isBusy) const LinearProgressIndicator(),
        if (_result case final result?) _ResultNote(result),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            FilledButton(
                onPressed: _isBusy ? null : _save, child: const Text("Save")),
            if (!isJenkins)
              OutlinedButton(
                onPressed: _isBusy ? null : _test,
                child: const Text("Test connection"),
              ),
            if (saved != null)
              TextButton(
                onPressed: _isBusy ? null : _remove,
                child:
                    const Text("Remove", style: TextStyle(color: Colors.red)),
              ),
          ],
        ),
      ],
    );
  }
}

class _ResultNote extends StatelessWidget {
  const _ResultNote(this.result);

  final ConnectionTest result;

  @override
  Widget build(BuildContext context) {
    final (color, background, icon) = result.ok
        ? (
            const Color(0xFF166534),
            const Color(0xFFDCFCE7),
            Icons.check_circle_rounded
          )
        : (
            const Color(0xFFB91C1C),
            const Color(0xFFFEE2E2),
            Icons.error_outline_rounded
          );
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
            color: background, borderRadius: BorderRadius.circular(10)),
        child: Row(
          spacing: 10,
          children: [
            Icon(icon, color: color),
            Expanded(
                child: Text(result.message,
                    style: TextStyle(
                        color: color, fontWeight: FontWeight.w600))),
          ],
        ),
      ),
    );
  }
}
