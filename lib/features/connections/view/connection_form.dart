import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

/// Adds, changes, tests or removes one login. Show it only once the saved
/// logins are loaded.
class ConnectionForm extends ConsumerStatefulWidget {
  const ConnectionForm(this.kind,
      {super.key, this.saved, this.onBack, this.onRemoved});

  final ConnectionKind kind;

  /// The login to change. Null adds a new one.
  final SavedConnection? saved;

  /// Leads back to the list of logins, if there is one.
  final VoidCallback? onBack;
  final VoidCallback? onRemoved;

  @override
  ConsumerState<ConnectionForm> createState() => _ConnectionFormState();
}

class _ConnectionFormState extends ConsumerState<ConnectionForm> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _secret = TextEditingController();

  /// Null until it has been saved for the first time.
  late int? _id = widget.saved?.id;
  late final Map<String, TextEditingController> _values;
  bool _isBusy = false;
  ConnectionTest? _result;

  ConnectionKind get _kind => widget.kind;

  /// There is only one Jenkins user, so it needs no name.
  bool get _hasName => _kind != ConnectionKind.jenkins;

  SavedConnection? _find(Connections? logins) =>
      logins?.where((login) => login.id == _id).firstOrNull;

  Map<String, String> get _details => {
        for (final MapEntry(:key, :value) in _values.entries)
          key: value.text.trim(),
      };

  @override
  void initState() {
    super.initState();
    final saved = widget.saved?.details;
    final others = ref.read(connectionsViewModelProvider).value ?? const [];
    _name.text = widget.saved?.name ??
        (others.ofKind(_kind).isEmpty ? _kind.label : '');
    _values = {
      for (final field in _kind.fields)
        field.key:
            TextEditingController(text: saved?[field.key] ?? field.initial),
    };
  }

  @override
  void dispose() {
    for (final controller in [_name, _secret, ..._values.values]) {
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
      final saved = await ref
          .read(connectionsViewModelProvider.notifier)
          .save(_kind, _id, _name.text.trim(), _details, _secret.text);
      if (mounted) {
        _id = saved.id;
        _secret.clear();
      }
      return ConnectionTest(ok: true, message: "${saved.name} is saved.");
    });
  }

  void _test() {
    if (!_formKey.currentState!.validate()) return;
    _run(() => ref
        .read(connectionsViewModelProvider.notifier)
        .test(_kind, _id, _details, _secret.text));
  }

  Future<void> _remove(SavedConnection saved) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text("Remove ${saved.name}?"),
        content: Text("Its details${saved.hasSecret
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
      await ref.read(connectionsViewModelProvider.notifier).remove(saved);
      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text("${saved.name} is removed.")));
        widget.onRemoved?.call();
      }
      return const ConnectionTest(ok: true, message: "Removed.");
    });
  }

  String? _nameProblem(String name, Connections logins) => name.isEmpty
      ? "Fill in this field"
      : logins.ofKind(_kind).any((other) =>
              other.id != _id && other.name.toLowerCase() == name.toLowerCase())
          ? "Another login already has this name"
          : null;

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
    final logins = ref.watch(connectionsViewModelProvider).value ?? const [];
    final saved = _find(logins);
    final hasSavedSecret = saved?.hasSecret ?? false;
    final isJenkins = _kind == ConnectionKind.jenkins;
    final needsSecret = !isJenkins || _values["password"]!.text == ownPassword;
    return BillingPanel(
      title: isJenkins ? _kind.label : saved?.name ?? "Add ${_kind.label}",
      children: [
        if (widget.onBack case final onBack?)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _isBusy ? null : onBack,
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: Text("All ${_kind.label} logins"),
            ),
          ),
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
              if (_hasName)
                TextFormField(
                  controller: _name,
                  enabled: !_isBusy,
                  maxLength: 60,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: "Name",
                    hintText: "Client A",
                    helperText: "To tell your logins apart",
                    counterText: "",
                  ),
                  validator: (value) => _nameProblem(value!.trim(), logins),
                ),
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
                onPressed: _isBusy ? null : () => _remove(saved),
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
