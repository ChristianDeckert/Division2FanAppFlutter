import 'dart:developer' as developer;

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/l10n/l10n.dart';

/// Opens [url] in the browser or the app that handles it, like a SwiftUI `Link`. A failure is
/// logged and shown in a snack bar.
Future<void> openExternalLink(BuildContext context, Uri url) async {
  final messenger = ScaffoldMessenger.of(context);
  final message = context.l10n.linkCouldNotBeOpened;
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    developer.log('No app opened $url', name: 'links', level: 1000);
  } on Object catch (error) {
    developer.log('Opening $url failed: $error', name: 'links', level: 1000);
  }
  messenger.showSnackBar(SnackBar(content: Text(message)));
}
