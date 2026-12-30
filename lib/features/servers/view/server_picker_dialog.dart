import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/core/network/api_exception.dart';
import 'package:aqvionai/features/auth/view_model/account_provider.dart';
import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view_model/server_list_view_model.dart';

/// The chosen server, or null to enter the details by hand.
typedef ServerChoice = ({SavedServer? server});

/// Asks for a server. Returns null if the user cancels.
Future<ServerChoice?> chooseServer(
  NavigatorState navigator,
  ThemeData theme, {
  bool allowManual = false,
}) => showDialog<ServerChoice>(
  context: navigator.context,
  builder: (_) => Theme(
    data: theme,
    child: ServerPickerDialog(
      title: 'Choose a server',
      allowManual: allowManual,
    ),
  ),
);

/// Asks which server to open. Returns a [ServerChoice], or null
/// if the user cancels.
class ServerPickerDialog extends ConsumerWidget {
  const ServerPickerDialog({
    super.key,
    required this.title,
    this.allowManual = false,
  });

  final String title;

  /// Whether the details of another server can be entered. Hidden from users
  /// who need an admin's approval, until they have one for some server.
  final bool allowManual;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    void choose(SavedServer? server) =>
        Navigator.pop<ServerChoice>(context, (server: server));

    final servers = ref.watch(serverListViewModelProvider);
    final account = ref.watch(accountProvider).value;
    final showManual =
        allowManual &&
        account != null &&
        (account.canManageServers ||
            (servers.value?.any((server) => server.canConnect) ?? false));

    return AlertDialog(
      title: Text(title),
      contentPadding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ...switch (servers) {
                AsyncError(:final error) => [
                  _note(
                    colors,
                    error is ApiException
                        ? error.message
                        : 'Your saved servers could not be loaded.',
                  ),
                ],
                AsyncValue(value: final servers?) => [
                  if (servers.isEmpty)
                    _note(colors, 'You have no saved servers yet.'),
                  for (final server in servers)
                    _option(
                      colors: colors,
                      icon: Icons.dns_rounded,
                      title: server.name,
                      subtitle: !server.canConnect
                          ? 'Needs approval. Ask for it in Server List.'
                          : '${server.username}@${server.host}'
                                '${server.sshKeyName == null ? ', no key stored' : ''}',
                      onTap: server.canConnect ? () => choose(server) : null,
                    ),
                ],
                _ => [
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: CircularProgressIndicator(),
                  ),
                ],
              },
              if (showManual) ...[
                Divider(color: colors.outlineVariant),
                _option(
                  colors: colors,
                  icon: Icons.edit_outlined,
                  title: 'Another server',
                  subtitle: 'Enter the address and choose a key',
                  onTap: () => choose(null),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  Widget _note(ColorScheme colors, String text) => Padding(
    padding: const EdgeInsets.all(12),
    child: Text(text, style: TextStyle(color: colors.onSurfaceVariant)),
  );

  Widget _option({
    required ColorScheme colors,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) => ListTile(
    enabled: onTap != null,
    leading: Icon(
      onTap == null ? Icons.lock_outline_rounded : icon,
      color: onTap == null ? colors.onSurfaceVariant : colors.primary,
    ),
    title: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(subtitle, style: TextStyle(color: colors.onSurfaceVariant)),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    onTap: onTap,
  );
}
