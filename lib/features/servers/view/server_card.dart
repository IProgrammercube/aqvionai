import 'package:flutter/material.dart';

import 'package:aqvionai/features/servers/model/saved_server.dart';
import 'package:aqvionai/features/servers/view/servers_theme.dart';

const serverCardBlue = Color(0xFF3449B8);
const _radius = 12.0;

/// A saved server with its details and what can be done with it.
class ServerCard extends StatelessWidget {
  const ServerCard({
    super.key,
    required this.server,
    required this.onConnect,
    required this.onActivity,
    required this.onFiles,
    required this.onServices,
    required this.onRequestAccess,
    this.onRemove,
  });

  final SavedServer server;
  final VoidCallback onConnect;
  final VoidCallback onActivity;
  final VoidCallback onFiles;
  final VoidCallback onServices;
  final VoidCallback onRequestAccess;

  /// Null if the user may not remove it.
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final cloud = [?server.cloudProvider, ?server.cloudRegion].join(', ');
    final keyName = server.sshKeyName;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(_radius),
      ),
      // In front of the content, and behind the blue edge.
      foregroundDecoration: const _CardOutline(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFFE8ECFB),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.dns_outlined,
                          size: 24,
                          color: serverCardBlue,
                        ),
                      ),
                      if (onRemove != null)
                        IconButton(
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: serversMutedText,
                          ),
                          tooltip: "Remove",
                          onPressed: onRemove,
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    server.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    server.description ?? "No description",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      color: serversMutedText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _detail("SSH address", "${server.username}@${server.host}"),
                  _detail("Port", "${server.port}"),
                  _detail("Cloud and zone", cloud),
                  _detail("Instance ID", server.cloudInstanceId),
                  _detail("Group", server.group),
                  _detail(
                    "Key file",
                    keyName == null ? null : "$keyName (encrypted)",
                  ),
                  if (server.tags.isNotEmpty)
                    _detail("Tags", server.tags.join(", ")),
                  const SizedBox(height: 14),
                  // Keeps the buttons of all cards in a row in line.
                  const Spacer(),
                  if (server.canConnect) ...[
                    FilledButton(
                      onPressed: onConnect,
                      child: const Text("Connect"),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      spacing: 8,
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onFiles,
                            child: const Text("Files"),
                          ),
                        ),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: onActivity,
                            child: const Text("Activity"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: onServices,
                      child: const Text("Services & Logs"),
                    ),
                  ] else
                    ..._accessRequest(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _accessRequest() {
    final isWaiting = server.access == ServerAccess.pending;
    return [
      Text(switch (server.access) {
        ServerAccess.pending => "Your request is waiting for an admin.",
        ServerAccess.declined => "An admin disapproved your access.",
        _ => "An admin has to approve your access first.",
      }, style: const TextStyle(fontSize: 13, color: serversMutedText)),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: isWaiting ? null : onRequestAccess,
        icon: Icon(
          isWaiting ? Icons.hourglass_top_rounded : Icons.lock_outline_rounded,
          size: 18,
        ),
        label: Text(switch (server.access) {
          ServerAccess.pending => "Waiting for approval",
          ServerAccess.declined => "Request again",
          _ => "Request access",
        }),
      ),
    ];
  }

  Widget _detail(String label, String? value) {
    final isMissing = value == null || value.isEmpty;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: serversLine)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, color: serversMutedText),
          ),
          Expanded(
            child: Text(
              isMissing ? "Not set" : value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isMissing ? FontWeight.w400 : FontWeight.w600,
                color: isMissing ? serversMutedText : serversText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// A thin grey outline with a blue top edge that follows the corners.
class _CardOutline extends Decoration {
  const _CardOutline();

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) =>
      const _CardOutlinePainter();
}

class _CardOutlinePainter extends BoxPainter {
  const _CardOutlinePainter();

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final card = RRect.fromRectAndRadius(
      offset & configuration.size!,
      const Radius.circular(_radius),
    );
    canvas.drawRRect(
      card.deflate(0.5),
      Paint()
        ..color = serversLine
        ..style = PaintingStyle.stroke,
    );
    final whole = Path()..addRRect(card);
    canvas.drawPath(
      Path.combine(
        PathOperation.difference,
        whole,
        whole.shift(const Offset(0, 4)),
      ),
      Paint()..color = serverCardBlue,
    );
  }
}

/// An empty place in the list, to add a server.
class AddServerCard extends StatelessWidget {
  const AddServerCard({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      foregroundPainter: const _DashedOutline(),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: BorderRadius.circular(_radius),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 130),
            child: const Center(
              child: Text(
                "+ Add server",
                style: TextStyle(
                  color: serverCardBlue,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline();

  static const _dash = 5.0;
  static const _gap = 3.0;

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          const Radius.circular(_radius),
        ),
      );
    final paint = Paint()
      ..color = const Color(0xFF9AA3BC)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8;
    for (final line in outline.computeMetrics()) {
      for (var at = 0.0; at < line.length; at += _dash + _gap) {
        canvas.drawPath(line.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) => false;
}
