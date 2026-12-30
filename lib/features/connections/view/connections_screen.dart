import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:aqvionai/features/billing/view/billing_widgets.dart';
import 'package:aqvionai/features/connections/model/connection.dart';
import 'package:aqvionai/features/connections/view/configure_jenkins.dart';
import 'package:aqvionai/features/connections/view/connection_form.dart';
import 'package:aqvionai/features/connections/view_model/connections_view_model.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';
import 'package:aqvionai/features/team/view/member_widgets.dart';

IconData _icon(ConnectionKind? kind) => switch (kind) {
  ConnectionKind.git => Icons.merge_type_rounded,
  ConnectionKind.jfrog => Icons.inventory_2_outlined,
  ConnectionKind.docker => Icons.directions_boat_outlined,
  ConnectionKind.quay => Icons.layers_outlined,
  ConnectionKind.jenkins => Icons.person_outline_rounded,
  null => Icons.settings_outlined,
};

/// Forms for Git, JFrog, registries and the Jenkins user, and a page that
/// configures Jenkins with them.
class ConnectionsScreen extends ConsumerStatefulWidget {
  const ConnectionsScreen({super.key});

  @override
  ConsumerState<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends ConsumerState<ConnectionsScreen> {
  static const _pages = [...ConnectionKind.values, null];

  /// Null is the page that configures Jenkins.
  ConnectionKind? _page = ConnectionKind.git;

  @override
  Widget build(BuildContext context) {
    final connections = ref.watch(connectionsViewModelProvider);
    return Theme(
      data: serversTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text("Jenkins & Connections")),
        body: switch (connections) {
          AsyncValue(value: final saved?) => _content(saved),
          AsyncError(:final error) => BillingLoadError(
            error,
            onRetry: () => ref.invalidate(connectionsViewModelProvider),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _content(Connections saved) => SingleChildScrollView(
    padding: const EdgeInsets.all(20),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1000),
        child: LayoutBuilder(
          builder: (context, box) {
            final isWide = box.maxWidth >= 720;
            final content = Column(
              key: const ValueKey('content'),
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // The others stay alive, so nothing typed is lost.
                for (final page in _pages)
                  Offstage(
                    offstage: page != _page,
                    child: ExcludeFocus(
                      excluding: page != _page,
                      child: page == null
                          ? ConfigureJenkins(
                              onEdit: (kind) => setState(() => _page = kind),
                            )
                          : ConnectionForm(page),
                    ),
                  ),
              ],
            );
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 18,
              children: [
                const _PreviewNote(),
                if (!isWide)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final page in _pages)
                        ChoiceChip(
                          avatar: Icon(
                            saved.containsKey(page)
                                ? Icons.check_rounded
                                : _icon(page),
                          ),
                          showCheckmark: false,
                          label: Text(page?.label ?? "Configure Jenkins"),
                          selected: page == _page,
                          onSelected: (_) => setState(() => _page = page),
                        ),
                    ],
                  ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (isWide) ...[
                      SizedBox(width: 250, child: _menu(saved)),
                      const SizedBox(width: 18),
                    ],
                    Expanded(key: const ValueKey('page'), child: content),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    ),
  );

  Widget _menu(Connections saved) => TeamPanel(
    child: Material(
      color: Colors.transparent,
      child: Column(
        children: [
          for (final page in _pages) ...[
            if (page == null) const Divider(height: 1, color: serversLine),
            ListTile(
              leading: Icon(_icon(page)),
              title: Text(page?.label ?? "Configure Jenkins"),
              trailing: saved.containsKey(page)
                  ? const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF15803D),
                      semanticLabel: "Added",
                    )
                  : null,
              selected: page == _page,
              selectedTileColor: const Color(0xFFEEF2FF),
              onTap: () => setState(() => _page = page),
            ),
          ],
        ],
      ),
    ),
  );
}

class _PreviewNote extends StatelessWidget {
  const _PreviewNote();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: const Color(0xFFFEF3C7),
      borderRadius: BorderRadius.circular(12),
    ),
    child: const Row(
      spacing: 12,
      children: [
        Icon(Icons.info_outline_rounded, color: Color(0xFF92400E)),
        Expanded(
          child: Text(
            "Logins are saved encrypted. Testing one changes nothing at the "
            "other side. Configure Jenkins gives the logins you choose to the "
            "Jenkins of one server.",
            style: TextStyle(color: Color(0xFF92400E), height: 1.4),
          ),
        ),
      ],
    ),
  );
}
