import 'package:flutter/material.dart';

import 'package:aqvionai/features/files/view/files_theme.dart';
import 'package:aqvionai/features/installer/model/server_package.dart';

const installerGreen = Color(0xFF15803D);
const installerAmber = Color(0xFFB45309);
const installerMuted = Color(0xFF475569);

/// White box with a title, as used on the whole screen.
class InstallerCard extends StatelessWidget {
  const InstallerCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          side: const BorderSide(color: Color(0xFFE2E8F0)),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Padding(padding: const EdgeInsets.all(22), child: child),
      );
}

const installerTitle = TextStyle(fontSize: 18, fontWeight: FontWeight.w700);

(IconData, Color) packageLook(ServerPackage package) => switch (package) {
      ServerPackage.docker => (
          Icons.directions_boat_filled,
          const Color(0xFF0284C7)
        ),
      ServerPackage.podman => (Icons.widgets_rounded, const Color(0xFF7C3AED)),
      ServerPackage.java => (Icons.coffee_rounded, const Color(0xFFC2410C)),
      ServerPackage.jenkins => (
          Icons.engineering_rounded,
          const Color(0xFFB45309)
        ),
      ServerPackage.nodejs => (Icons.hexagon_rounded, const Color(0xFF15803D)),
      ServerPackage.git => (Icons.call_split_rounded, const Color(0xFFDC2626)),
      ServerPackage.nginx => (Icons.language_rounded, const Color(0xFF059669)),
      ServerPackage.mariadb => (Icons.storage_rounded, const Color(0xFF0F766E)),
      ServerPackage.postgresql => (
          Icons.table_chart_rounded,
          const Color(0xFF1D4ED8)
        ),
      ServerPackage.redis => (Icons.bolt_rounded, const Color(0xFFB91C1C)),
      ServerPackage.python => (
          Icons.code_rounded,
          const Color(0xFF1D4ED8)
        ),
      ServerPackage.zip => (
          Icons.folder_zip_rounded,
          const Color(0xFFB45309)
        ),
      ServerPackage.vim => (
          Icons.edit_note_rounded,
          const Color(0xFF15803D)
        ),
      ServerPackage.nano => (
          Icons.edit_rounded,
          const Color(0xFF7C3AED)
        ),
      ServerPackage.curl => (
          Icons.swap_horiz_rounded,
          const Color(0xFF0F766E)
        ),
      ServerPackage.wget => (
          Icons.download_rounded,
          const Color(0xFF0284C7)
        ),
      ServerPackage.maven => (
          Icons.construction_rounded,
          const Color(0xFFC2410C)
        ),
      ServerPackage.ansible => (
          Icons.account_tree_rounded,
          const Color(0xFFB91C1C)
        ),
      ServerPackage.jq => (
          Icons.data_object_rounded,
          const Color(0xFF4F46E5)
        ),
      ServerPackage.tmux => (
          Icons.terminal_rounded,
          const Color(0xFF334155)
        ),
      ServerPackage.rsync => (
          Icons.sync_rounded,
          const Color(0xFF059669)
        ),
      ServerPackage.tree => (
          Icons.park_rounded,
          const Color(0xFF4D7C0F)
        ),
    };

class PackageIcon extends StatelessWidget {
  const PackageIcon({super.key, required this.package, this.size = 42});

  final ServerPackage package;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = packageLook(package);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size / 4),
      ),
      child: Icon(icon, color: color, size: size * 0.56),
    );
  }
}

/// What can be installed, and what already is.
class PackageCard extends StatelessWidget {
  const PackageCard({
    super.key,
    required this.package,
    required this.info,
    required this.onTap,
  });

  final ServerPackage package;
  final ServerInfo info;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final installed = info.installed[package];
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFE2E8F0)),
        borderRadius: BorderRadius.circular(14),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 14,
            children: [
              PackageIcon(package: package),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                  children: [
                    Text(package.label,
                        style: const TextStyle(
                            fontSize: 16, fontWeight: FontWeight.w700)),
                    Text(package.description,
                        style: const TextStyle(
                            color: installerMuted, fontSize: 13, height: 1.4)),
                    const SizedBox(height: 2),
                    if (installed != null)
                      Row(
                        spacing: 5,
                        children: [
                          const Icon(Icons.check_circle_rounded,
                              size: 16, color: installerGreen),
                          Flexible(
                            child: Text(
                              'Installed ${installed.version}'.trim(),
                              style: const TextStyle(
                                  color: installerGreen,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600),
                            ),
                          ),
                        ],
                      )
                    else
                      Text(
                        info.offers(package) ? 'Not installed' : 'Not available',
                        style: const TextStyle(
                            color: installerMuted, fontSize: 13),
                      ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: installerMuted),
            ],
          ),
        ),
      ),
    );
  }
}

/// The result of checking the server for one package.
class CheckList extends StatelessWidget {
  const CheckList({super.key, required this.checks});

  final List<ServerCheck> checks;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          for (final (:result, :text) in checks)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 9,
              children: [
                switch (result) {
                  CheckResult.good => const Icon(Icons.check_circle_rounded,
                      size: 19, color: installerGreen, semanticLabel: 'OK'),
                  CheckResult.warning => const Icon(Icons.warning_rounded,
                      size: 19,
                      color: installerAmber,
                      semanticLabel: 'Warning'),
                  CheckResult.problem => const Icon(Icons.cancel_rounded,
                      size: 19, color: filesRed, semanticLabel: 'Problem'),
                },
                Expanded(
                    child: Text(text, style: const TextStyle(height: 1.4))),
              ],
            ),
        ],
      );
}

/// Two fields next to each other, or below each other on phones.
class FieldPair extends StatelessWidget {
  const FieldPair(this.first, this.second, {super.key});

  final Widget first;
  final Widget second;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (_, constraints) => constraints.maxWidth < 420
            ? Column(spacing: 14, children: [first, second])
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 16,
                children: [Expanded(child: first), Expanded(child: second)],
              ),
      );
}

class Labelled extends StatelessWidget {
  const Labelled({super.key, required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 7,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
          child,
        ],
      );
}

/// A folder or file on the server that the user may want to copy.
class PathLine extends StatelessWidget {
  const PathLine({super.key, required this.title, required this.path});

  final String title;
  final String path;

  @override
  Widget build(BuildContext context) => SelectableText.rich(
        TextSpan(children: [
          TextSpan(text: '$title: '),
          TextSpan(
              text: path,
              style: filesMono.copyWith(fontWeight: FontWeight.w600)),
        ]),
        style: const TextStyle(height: 1.4),
      );
}
