import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens a page in the user's browser. Returns whether that worked.
final openInBrowserProvider = Provider<Future<bool> Function(String url)>(
    (ref) => (url) async {
          try {
            return await launchUrl(Uri.parse(url),
                mode: LaunchMode.externalApplication);
          } on Exception {
            return false;
          }
        });
